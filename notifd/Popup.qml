pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: card

    property var notif: null
    property var theme: ({})
    property color accent: "#60a5fa"
    property string label: ""
    property int timeoutMs: 6000
    property int gen: 0            // bumps when the notification is replaced; restarts the timer
    property bool active: true     // only the popup actually shown in its zone is active

    property bool pinned: false        // a pinned popup stays until you dismiss it
    property real bgOpacity: 1         // background opacity (text stays solid)
    property string fontFamily: ""     // "" = the system font
    property real fontSize: 12         // body text size in px; the title is 2 larger, the app line 1 smaller
    property bool noFocus: false       // never takes keyboard focus: no reply box
    property bool clickThrough: false  // clicks pass through to what is underneath
    property bool handleOnLeft: false  // which edge carries the resize handle (the one facing the screen's inside)
    property bool centered: false      // a centred popup grows on both sides, so the handle moves it twice as fast
    property real maxWidth: 1200
    property string timerStyle: "none"   // how the time left is shown: any of line, circle, frame (comma separated), or none
    property bool media: true; property bool players: false   // large pictures; audio/video players are off unless a rule enables them (a notification can name any local file)
    property var samples: []             // transfer measurements (see TransferChart.qml); 2 or more make the popup expandable
    property string chartDefault: "line"; property bool hideText: false   // the screen is being shared: app name and icon only
    property string chartMode: ""       // this popup's own choice; empty = the default
    property bool graphOpen: false
    property bool graphHeld: false       // opened by hand: holds the popup like a hover (one open by the transfer.open setting does not)
    property string priority: "normal"   // low / normal / high / urgent; shown as a small badge when above normal
    property int stackCount: 1          // >1: this popup stands for a stack of that many notifications
    property bool stackExpanded: false
    property bool held: false           // the pointer is on this popup's pill (see Pill.qml): the time left waits, as it does for the card
    property real contentOpacity: 1     // the card's contents while it grows out of its pill (its frame is always solid)
    property int moveMs: 220; property int hoverMs: 100     // see Motion.qml
    property bool collapsible: false    // opened from a pill by a click: a button beside Pin makes it a pill again
    readonly property bool busy: replyBox.focused || mediaPlaying || graphHeld || gripArea.pressed || actionsRow.menuOpen   // in use: a card opened from a pill stays open

    signal dismissed()
    signal actionRan()      // one of the buttons ran: the daemon may bring the app's window forward
    signal viewed()         // "View" was pressed: the daemon goes to the notification's source (see NotifButtons.qml)
    signal expired()
    signal pinToggled()
    signal stackToggled()
    signal stackClosed()    // the X of a collapsed stack: all of it goes, unread
    signal resized(real width)
    signal collapse()

    // theme with fallbacks, so a partial theme in rules.json still works
    readonly property color cCard: theme.card ?? "#1d1f27"
    readonly property color cBorder: theme.border ?? "#2c2f3a"
    readonly property color cText: theme.text ?? "#f2f3f7"
    readonly property color cSub: theme.subtext ?? "#b9bccb"
    readonly property color cButton: theme.button ?? "#272a36"
    readonly property color cButtonHover: theme.buttonHover ?? "#323646"

    // A notification object can vanish (closed) while its popup is still fading out; read through guards.
    // the buttons: "View" (the way to the notification's source), then the app's own. A click on the card only closes it.
    property var hasIcon: name => true   // whether the icon theme has this name (the daemon asks Quickshell)
    property bool canOpenApp: false      // the daemon knows an app to bring forward or start for this one
    readonly property var acts: buttonList.list(notif, canOpenApp)
    NotifButtons { id: buttonList }
    readonly property bool resident: notif ? notif.resident === true : false
    // freedesktop "value" hint: 0-100 progress, or -1 when absent
    readonly property int progress: {
        const v = notif && notif.hints ? notif.hints["value"] : undefined
        return (typeof v === "number" && v >= 0 && v <= 100) ? v : -1
    }

    // ---- untrusted text handling -------------------------------------------------
    // Notification text comes from apps and web pages. Titles are shown as plain text;
    // the body keeps only <b>, <i>, <u> and <br>. Images, links and every other tag are
    // dropped so a notification can never make this machine fetch a URL.
    function safeBody(s) {
        if (!s) return ""
        return String(s)
            .replace(/<\s*(\/?)\s*(b|i|u)\s*>/gi, "\u0001$1$2\u0002")
            .replace(/<\s*br\s*\/?\s*>/gi, "\u0001br\u0002")
            .replace(/<[^>]*>/g, "")
            .replace(/</g, "&lt;")       // a tag that never ends: Qt would still read it, and fetch the picture an <img> names
            .replace(/\u0001(\/?)(b|i|u|br)\u0002/g, "<$1$2>")
    }
    // The body as one run of plain text, for places that draw no markup.
    function plainBody(s) {
        const names = { lt: "<", gt: ">", quot: "\"", apos: "'", "#39": "'", amp: "&" }
        return safeBody(s).replace(/<[^>]*>/g, " ").replace(/&(lt|gt|quot|apos|#39|amp);/g, (m, n) => names[n]).replace(/\s+/g, " ").trim()
    }
    // Only local files, Quickshell's own image providers and theme icon names are loaded.
    function iconSource(src) {
        if (!src) return ""
        if (src.startsWith("file://")) return src
        if (src.startsWith("/")) return "file://" + src
        if (src.startsWith("image://icon/") || src.startsWith("image://qsimage/")) return src
        if (/^[A-Za-z0-9._+-]+$/.test(src)) return "image://icon/" + src
        return ""
    }
    // The small icon: a file path Quickshell hands over as image://icon//path is loaded as the file, so a file that is gone (a
    // browser deletes a notification's icon file once it replaces or closes it) shows no icon rather than the provider's checkerboard.
    function smallIconSource(src) {
        const s = iconSource(src)
        if (s.startsWith("image://icon//")) return "file://" + s.slice("image://icon/".length)
        // a name the icon theme doesn't have would be drawn as the provider's checkerboard too: no icon is better
        return s.startsWith("image://icon/") && !hasIcon(s.slice("image://icon/".length)) ? "" : s
    }
    // The large picture is a real image only: a file or the notification's own image data.
    // A theme icon name is left to the small icon, and the picture never goes through
    // image://icon. That provider calls QIcon off the GUI thread when the Image is
    // asynchronous, racing the small icon's load of the same name, and crashed notifd.
    function pictureSource(src) {
        const s = iconSource(src)
        return s.startsWith("file://") || s.startsWith("image://qsimage/") ? s : ""
    }

    // ---- media: a large picture, and a player for a local audio/video file (never anything remote; see MediaFile.qml)
    MediaFile { id: mediaFiles }
    readonly property var mediaFile: (media && players && notif && notif.hints) ? mediaFiles.fileFor(notif.hints) : null
    property bool mediaPlaying: false

    function sendReply(text) {
        const t = (text || "").trim()
        if (t === "" || !notif) return
        notif.sendInlineReply(t)
        replyBox.clear()
        if (!resident) dismissed()
    }

    // theme.density "compact": a smaller icon and less room around the text
    readonly property bool compact: theme.density === "compact"
    readonly property real pad: compact ? 8 : 12
    readonly property real iconSize: compact ? 28 : 40
    implicitHeight: content.implicitHeight + 2 * pad
    radius: Math.min(height / 2, theme.radius ?? 12)
    clip: height < implicitHeight       // growing or shrinking (see PillSlot.qml): what doesn't fit yet waits
    // uQ's rule for controls inside a card: the theme radius minus 2 (pills cap it at half their height)
    readonly property real controlRadius: Math.max(0, (theme.radius ?? 12) - 2)
    color: Qt.rgba(cCard.r, cCard.g, cCard.b, cCard.a * bgOpacity)
    border.width: pinned ? 2 : 1
    border.color: pinned ? accent : (hover.hovered || held ? Qt.lighter(accent, 1.2) : Qt.rgba(cBorder.r, cBorder.g, cBorder.b, cBorder.a * Math.max(bgOpacity, 0.4)))
    Behavior on border.color { ColorAnimation { duration: card.hoverMs } }

    Accessible.role: Accessible.AlertMessage      // read out by screen readers
    Accessible.name: notif ? ((notif.appName || notif.desktopEntry || "Notification") + (hideText ? "" : ": " + notif.summary)) : "Notification"
    Accessible.description: notif && !hideText ? card.plainBody(notif.body) : ""
    HoverHandler { id: hover }
    // uq-nav: popups never take the keyboard; the notification centre has every notification: Delete there dismisses it, Enter on a stack opens it
    TapHandler { enabled: card.active && !card.clickThrough; onTapped: {
        if (actionsRow.hovered || replyBox.hovered || pinPill.hovered || stackBadge.hovered || collapseBtn.hovered || mediaHover.hovered || graphBox.hovered || gripArea.containsMouse || gripArea.pressed) return
        // a collapsed stack opens when clicked; anything else is dismissed, and nothing more: "View" is the way to its source
        if (card.stackCount > 1 && !card.stackExpanded) card.stackToggled(); else card.dismissed()
    } }

    // timeout: counted only while nothing holds it (hover, reply box, pin, player, graph), and started again when the notification is replaced.
    // timeoutMs 0 means "never expire" (the app asked for a persistent notification). `remaining` (1 to 0) drives the timer indicators.
    property real elapsed: 0
    readonly property real remaining: timeoutMs > 0 ? Math.max(0, 1 - elapsed / timeoutMs) : 1
    onGenChanged: { elapsed = 0; since = Date.now() }
    // when it arrived, on the app line as macOS shows it ("now", "2 min"); a replaced notification counts as new
    property real since: Date.now(); property real now: Date.now()
    Timer { interval: 30000; repeat: true; running: card.active; onTriggered: card.now = Date.now() }
    Timer {
        id: clock
        property real last: 0
        // about one pixel of the countdown a tick (a short time moves smoothly, a long one redraws no more than it has to), and
        // when nothing shows the time, only a few ticks a second
        interval: Math.max(16, Math.min(card.showTimer ? Math.min(100, card.timeoutMs / Math.max(1, card.width)) : 250, card.timeoutMs - card.elapsed))
        repeat: true
        running: card.active && !card.pinned && !card.paused && card.timeoutMs > 0 && card.notif !== null
        onRunningChanged: last = Date.now()
        onTriggered: { const n = Date.now(); card.elapsed += n - last; last = n; if (card.elapsed >= card.timeoutMs) card.expired() }
    }
    // which indicators to show: timerStyle holds any of "line", "circle", "frame" (comma separated), or "none"
    readonly property bool paused: hover.hovered || held || replyBox.focused || mediaPlaying || graphHeld     // the time left is waiting: its marks go faint
    readonly property bool showTimer: !pinned && timeoutMs > 0 && timerStyle !== "" && timerStyle !== "none"
    TimerIndicators {
        anchors.fill: parent
        visible: card.showTimer
        opacity: card.contentOpacity * (card.paused ? 0.45 : 1)
        fraction: card.remaining
        styles: card.timerStyle
        color: card.accent
        cornerRadius: card.radius
    }

    ColumnLayout {
        id: content
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: card.pad }
        spacing: card.compact ? 4 : 6
        opacity: card.contentOpacity

        RowLayout {
            spacing: 8
            Layout.fillWidth: true

            Image {
                source: card.notif ? card.smallIconSource(card.notif.image !== "" && !bigImage.visible && !card.hideText ? card.notif.image : card.notif.appIcon) : ""
                sourceSize.width: card.iconSize; sourceSize.height: card.iconSize
                Layout.preferredWidth: card.iconSize; Layout.preferredHeight: card.iconSize
                visible: status === Image.Ready
                fillMode: Image.PreserveAspectFit
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    text: (card.notif ? (card.notif.appName || card.notif.desktopEntry) : "") + (card.label !== "" ? "  ·  " + card.label : "") + "  ·  " + buttonList.ago(card.since, card.now)
                    textFormat: Text.PlainText
                    color: card.accent
                    font.pixelSize: Math.max(6, card.fontSize - 1)
                    font.family: card.fontFamily
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                Text {
                    text: card.hideText ? "Hidden while your screen is shared" : card.notif ? card.notif.summary : ""
                    textFormat: Text.PlainText
                    color: card.cText
                    font.pixelSize: card.fontSize + 2
                    font.family: card.fontFamily
                    font.weight: Font.DemiBold
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }

            // the circle that empties as the time runs out
            TimerRing {
                Layout.alignment: Qt.AlignTop
                visible: card.showTimer && card.timerStyle.indexOf("circle") >= 0
                opacity: card.paused ? 0.45 : 1
                fraction: card.remaining
                color: card.accent
                track: card.cBorder
            }
            // how many notifications this popup stands for, and the X that closes them all
            StackBadge { id: stackBadge; front: card; Layout.alignment: Qt.AlignTop }
            // priority above normal is marked
            Rectangle {
                Layout.alignment: Qt.AlignTop
                visible: card.priority === "high" || card.priority === "urgent"
                implicitWidth: prioLabel.implicitWidth + 10
                implicitHeight: prioLabel.implicitHeight + 4
                radius: Math.min(height / 2, card.controlRadius)
                color: card.priority === "urgent" ? "#f87171" : "#fbbf24"
                Text {
                    id: prioLabel
                    anchors.centerIn: parent
                    textFormat: Text.PlainText
                    text: card.priority === "urgent" ? "Urgent" : "High"
                    color: "#1a1a1a"
                    font.pixelSize: Math.max(6, card.fontSize - 2)
                    font.family: card.fontFamily
                    font.weight: Font.Bold
                }
            }

            PillButton {
                id: collapseBtn
                Layout.alignment: Qt.AlignTop
                visible: card.collapsible && !card.clickThrough; enabled: card.active      // (they keep their room while the popup leaves)
                popup: card; small: true; glyph: "up"
                Accessible.name: "Show less"
                onClicked: card.collapse()
            }
            PillButton {
                id: pinPill
                Layout.alignment: Qt.AlignTop
                visible: !card.clickThrough; enabled: card.active
                popup: card; small: true; on: card.pinned
                text: card.pinned ? "Pinned" : "Pin"
                onClicked: card.pinToggled()
            }
        }

        Text {
            visible: text !== "" && (card.theme.bodyLines ?? 4) > 0       // theme.bodyLines: 0 shows the title only
            text: card.notif && !card.hideText ? card.safeBody(card.notif.body) : ""
            textFormat: Text.StyledText
            color: card.cSub
            font.pixelSize: card.fontSize
            font.family: card.fontFamily
            wrapMode: Text.Wrap
            maximumLineCount: Math.max(1, card.theme.bodyLines ?? 4)
            elide: Text.ElideRight
            Layout.fillWidth: true
        }

        Image {      // a large picture (web push images, screenshots, covers); small images stay as the icon
            id: bigImage
            // a browser's picture arrives as a body <img>, which notify serve moves to the x-notifi-image hint
            source: card.media && card.notif && !card.hideText ? card.pictureSource((card.notif.hints && card.notif.hints["x-notifi-image"]) || card.notif.image) : ""
            visible: status === Image.Ready && implicitWidth >= 200
            Layout.fillWidth: true
            Layout.preferredHeight: visible ? Math.min(180, Math.round(width * implicitHeight / Math.max(1, implicitWidth))) : 0
            fillMode: Image.PreserveAspectFit
            asynchronous: true
        }

        // audio or video from a local file; loaded only when needed (needs Qt Multimedia)
        Loader {
            id: mediaLoader
            active: card.mediaFile !== null && !card.hideText
            visible: active && status === Loader.Ready
            Layout.fillWidth: true
            Layout.preferredHeight: visible && item ? item.implicitHeight : 0
            source: "Media.qml"
            onLoaded: {
                const m = { source: () => card.mediaFile ? card.mediaFile.url : "", kind: () => card.mediaFile ? card.mediaFile.kind : "audio", fg: () => card.cText, sub: () => card.cSub, track: () => card.cButton, accent: () => card.accent, fontFamily: () => card.fontFamily, fontSize: () => card.fontSize }
                for (const k in m) item[k] = Qt.binding(m[k])
                card.mediaPlaying = Qt.binding(() => item ? item.playing : false)
            }
            HoverHandler { id: mediaHover }
        }

        // progress bar for notifications that carry a "value" hint
        Rectangle {
            visible: card.progress >= 0
            Layout.fillWidth: true
            Layout.preferredHeight: 6
            radius: 3
            color: card.cButton
            Rectangle {
                width: parent.width * Math.max(0, card.progress) / 100
                height: parent.height
                radius: 3
                color: card.accent
                Behavior on width { NumberAnimation { duration: card.moveMs; easing.type: Easing.OutCubic } }
            }
        }

        // a download or transfer: expandable graph of its rate over time
        PopupGraph {
            id: graphBox
            visible: card.samples.length >= 2
            Layout.fillWidth: true
            controlRadius: card.controlRadius
            samples: card.samples; open: card.graphOpen; mode: card.chartMode; defaultMode: card.chartDefault
            accent: card.accent; cardColor: card.cCard; cText: card.cText; cSub: card.cSub; cButton: card.cButton; cBorder: card.cBorder
            fontFamily: card.fontFamily; fontSize: card.fontSize
            onModeChosen: m => card.chartMode = m
            onToggled: { card.graphOpen = !card.graphOpen; card.graphHeld = card.graphOpen }
        }

        // inline reply (chat apps): type and press Enter, Escape dismisses
        PopupReply {
            id: replyBox
            visible: card.notif !== null && card.notif.hasInlineReply === true && !card.noFocus
            Layout.fillWidth: true
            active: card.active; placeholder: card.notif && card.notif.inlineReplyPlaceholder && !card.hideText ? card.notif.inlineReplyPlaceholder : "Reply…"
            cText: card.cText; cSub: card.cSub; cButton: card.cButton; controlRadius: card.controlRadius; accent: card.accent; fontFamily: card.fontFamily; fontSize: card.fontSize
            onSubmitted: text => card.sendReply(text)
            onCancelled: card.dismissed()
        }

        PopupButtons {
            id: actionsRow
            popup: card
            visible: card.acts.length > 0 && !card.hideText        // button labels are app text too
            Layout.fillWidth: true
        }
    }

    // ---- resize handle: drag the edge that faces the screen's inside; the popup keeps its new width for as long as it lives
    Item {
        id: grip
        visible: card.active && !card.clickThrough
        width: 10
        anchors { top: parent.top; bottom: parent.bottom; topMargin: 14; bottomMargin: 14 }
        anchors.left: card.handleOnLeft ? parent.left : undefined
        anchors.right: card.handleOnLeft ? undefined : parent.right
        Rectangle {
            anchors.centerIn: parent
            width: 3; height: Math.min(parent.height, 28); radius: 1.5
            color: card.cSub
            opacity: gripArea.containsMouse || gripArea.pressed ? 0.8 : 0.0
            Behavior on opacity { NumberAnimation { duration: card.hoverMs } }
        }
        MouseArea {
            id: gripArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.SizeHorCursor
            property real startW: 0
            property real startX: 0
            onPressed: mouse => { startW = card.width; startX = mapToGlobal(mouse.x, mouse.y).x }
            onPositionChanged: mouse => {
                if (!pressed) return
                const dx = mapToGlobal(mouse.x, mouse.y).x - startX
                const k = card.centered ? 2 : 1
                const w = startW + (card.handleOnLeft ? -dx : dx) * k
                card.resized(Math.max(160, Math.min(card.maxWidth, w)))
            }
        }
    }
}
