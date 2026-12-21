pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts

// The slim form of a popup (popupStyle "pill"): one line with the icon, the app, the title, "View" and a close button. Everything
// else (the text, pictures, the app's other buttons, the reply box, Pin) is on the full card, which the pill opens into: when the
// pointer rests on it (pillExpand "hover") or when it is clicked (pillExpand "click"; the chevron says so).
// A click never goes to the notification's source, as on the card: in "hover" it closes the notification, in "click" it opens
// the card, and the close button closes it either way. The Popup behind it stays the one place that keeps the time, the theme
// and the buttons; this only draws them small.
Rectangle {
    id: pill
    required property var card           // the Popup this is the slim form of
    property bool expandOnClick: false   // pillExpand "click": a click opens the card, and a chevron shows that it does
    readonly property real pad: 6
    property bool bare: false            // it is turning into its card, or back: the card draws the frame
    property real wordsOpacity: 1        // and its line fades out, or in

    signal expand()
    readonly property alias viewButton: viewBtn
    readonly property alias closeButton: closeBtn
    readonly property alias titleText: titleLine
    readonly property alias bodyText: bodyLine

    readonly property var viewAct: {
        for (const a of card.acts)
            if (a.view === true || String(a.text ?? "").trim().toLowerCase() === "view") return a
        return null
    }
    readonly property bool usable: card.active && !card.clickThrough

    implicitHeight: Math.max(36, Math.round(card.fontSize * 1.5) + 18)
    // uQ's islands: the theme's corner, never more than a half circle
    radius: Math.min(height / 2, card.radius)
    color: bare ? "transparent" : card.color
    border.width: bare ? 0 : card.pinned ? 2 : 1
    border.color: card.pinned ? card.accent : (hover.hovered ? Qt.lighter(card.accent, 1.2) : Qt.rgba(card.cBorder.r, card.cBorder.g, card.cBorder.b, card.cBorder.a * Math.max(card.bgOpacity, 0.4)))
    Behavior on border.color { ColorAnimation { duration: pill.card.hoverMs } }

    Accessible.role: Accessible.AlertMessage
    Accessible.name: card.notif ? ((card.notif.appName || card.notif.desktopEntry || "Notification") + (card.hideText ? "" : ": " + card.notif.summary)) : "Notification"
    HoverHandler { id: hover }
    // a tap on one of the buttons is the button's own
    function onButton(pos) {
        for (const b of [viewBtn, closeBtn]) {
            const q = b.mapFromItem(pill, pos.x, pos.y)
            if (b.visible && b.contains(q)) return true
        }
        return false
    }
    // uq-nav: popups never take the keyboard; the notification centre has every notification: Enter on a stack opens it, Delete dismisses
    TapHandler { enabled: pill.usable; onTapped: point => {
        if (pill.onButton(point.position)) return
        if (pill.card.stackCount > 1 && !pill.card.stackExpanded) pill.card.stackToggled()
        else if (pill.expandOnClick) pill.expand()
        else pill.card.dismissed()
    } }

    readonly property alias timer: timerMarks
    TimerIndicators {
        id: timerMarks
        anchors.fill: parent
        visible: pill.card.showTimer && !pill.bare
        opacity: pill.card.paused ? 0.45 : 1
        fraction: pill.card.remaining
        styles: pill.card.progress >= 0 ? pill.card.timerStyle.replace("line", "") : pill.card.timerStyle   // the foot of the pill is the progress line's
        color: pill.card.accent
        cornerRadius: pill.radius
        // on the pill's bottom edge, clear of the text (4 px up it read as an underline under the words)
        lineInset: pill.radius; lineBottom: pill.border.width; lineHeight: 2
    }
    // a notification with a "value" hint: its progress along the foot of the pill
    Rectangle {
        visible: pill.card.progress >= 0 && !pill.bare
        anchors { left: parent.left; bottom: parent.bottom; leftMargin: pill.radius; bottomMargin: pill.border.width }
        width: Math.max(0, parent.width - 2 * pill.radius) * Math.max(0, pill.card.progress) / 100
        height: 2; radius: 1; color: pill.card.accent
        Behavior on width { NumberAnimation { duration: pill.card.moveMs; easing.type: Easing.OutCubic } }
    }

    RowLayout {
        anchors { fill: parent; leftMargin: pill.pad + 4; rightMargin: pill.pad }
        spacing: 8
        opacity: pill.wordsOpacity

        Image {
            source: pill.card.notif ? pill.card.smallIconSource(pill.card.notif.image !== "" && !pill.card.hideText ? pill.card.notif.image : pill.card.notif.appIcon) : ""
            sourceSize.width: 22; sourceSize.height: 22
            Layout.preferredWidth: 22; Layout.preferredHeight: 22
            visible: status === Image.Ready
            fillMode: Image.PreserveAspectFit
        }
        Text {
            text: pill.card.notif ? (pill.card.notif.appName || pill.card.notif.desktopEntry) : ""
            visible: text !== ""
            textFormat: Text.PlainText
            color: pill.card.accent
            font.pixelSize: Math.max(6, pill.card.fontSize - 1)
            font.family: pill.card.fontFamily
            font.weight: Font.DemiBold
            elide: Text.ElideRight
            Layout.maximumWidth: pill.width * 0.25
        }
        // the title, then the start of the text, in whatever room the buttons leave: words are cut short, the buttons never are
        // (as on macOS, where a banner's text truncates and its controls keep their size). The title comes first; the text
        // shows only when there is room for a few words of it.
        Item {
            id: words
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            implicitHeight: titleLine.implicitHeight
            clip: true
            Text {
                id: titleLine
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, parent.width)
                text: pill.card.hideText ? "Hidden while your screen is shared" : pill.card.notif ? pill.card.notif.summary : ""
                textFormat: Text.PlainText
                color: pill.card.cText
                font.pixelSize: pill.card.fontSize
                font.family: pill.card.fontFamily
                font.weight: Font.DemiBold
                elide: Text.ElideRight
                maximumLineCount: 1
            }
            Text {
                id: bodyLine
                readonly property real room: parent.width - x
                x: titleLine.width + (titleLine.text !== "" ? 8 : 0)
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(0, room)
                text: pill.card.notif && !pill.card.hideText ? pill.card.safeBody(pill.card.notif.body).replace(/<[^>]*>/g, " ").replace(/\s+/g, " ").trim() : ""
                visible: text !== "" && room >= Math.min(implicitWidth, 4 * pill.card.fontSize)
                textFormat: Text.PlainText
                color: pill.card.cSub
                font.pixelSize: pill.card.fontSize
                font.family: pill.card.fontFamily
                elide: Text.ElideRight
                maximumLineCount: 1
            }
        }
        // how many notifications this pill stands for (its close button closes them all)
        StackBadge { front: pill.card; withClose: false }
        // priority above normal: a dot in the badge's colour
        Rectangle {
            visible: pill.card.priority === "high" || pill.card.priority === "urgent"
            implicitWidth: 8; implicitHeight: 8; radius: 4
            color: pill.card.priority === "urgent" ? "#f87171" : "#fbbf24"
            Accessible.name: pill.card.priority === "urgent" ? "Urgent" : "High priority"
        }
        PillButton {
            id: viewBtn
            popup: pill.card
            visible: pill.viewAct !== null && !pill.card.clickThrough && !pill.card.hideText; enabled: pill.usable      // (the buttons keep their room while the pill leaves)
            text: "View"
            onClicked: {
                if (pill.viewAct.view) pill.card.viewed()
                else { pill.viewAct.invoke(); pill.card.actionRan() }
                if (!pill.card.resident) pill.card.dismissed()
            }
        }
        // "click" mode: the whole pill opens the card, and this says so (it is not a button of its own)
        PillGlyph {
            visible: pill.expandOnClick && !pill.card.clickThrough
            kind: "down"
            color: pill.card.cSub
        }
        PillButton {
            id: closeBtn
            popup: pill.card
            visible: !pill.card.clickThrough; enabled: pill.usable
            glyph: "close"
            Accessible.name: pill.card.stackCount > 1 && !pill.card.stackExpanded ? "Close all " + pill.card.stackCount + " (they stay unread)" : "Close"
            onClicked: pill.card.stackCount > 1 && !pill.card.stackExpanded ? pill.card.stackClosed() : pill.card.dismissed()
        }
    }
}
