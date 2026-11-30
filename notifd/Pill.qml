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

    signal expand()
    readonly property alias viewButton: viewBtn
    readonly property alias closeButton: closeBtn

    readonly property var viewAct: {
        for (const a of card.acts)
            if (a.view === true || String(a.text ?? "").trim().toLowerCase() === "view") return a
        return null
    }
    readonly property bool usable: card.active && !card.clickThrough

    implicitHeight: Math.max(36, Math.round(card.fontSize * 1.5) + 18)
    // uQ's islands: the theme's corner, never more than a half circle
    radius: Math.min(height / 2, card.radius)
    color: card.color
    border.width: card.pinned ? 2 : 1
    border.color: card.pinned ? card.accent : (hover.hovered ? Qt.lighter(card.accent, 1.2) : Qt.rgba(card.cBorder.r, card.cBorder.g, card.cBorder.b, card.cBorder.a * Math.max(card.bgOpacity, 0.4)))
    Behavior on border.color { ColorAnimation { duration: 100 } }

    transform: Translate { id: slide; x: pill.card.fromLeft ? -24 : 24 }
    Component.onCompleted: slideIn.start()
    NumberAnimation { id: slideIn; target: slide; property: "x"; to: 0; duration: 220; easing.type: Easing.OutCubic }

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
    TapHandler { enabled: pill.usable; onTapped: point => {
        if (pill.onButton(point.position)) return
        if (pill.card.stackCount > 1 && !pill.card.stackExpanded) pill.card.stackToggled()
        else if (pill.expandOnClick) pill.expand()
        else pill.card.dismissed()
    } }

    // the zone's accent stripe, as beside the card
    Rectangle { x: -(width + 3); height: parent.height; width: 4; radius: 2; color: pill.card.accent }

    TimerIndicators {
        anchors.fill: parent
        visible: pill.card.showTimer
        fraction: pill.card.remaining
        styles: pill.card.progress >= 0 ? pill.card.timerStyle.replace("line", "") : pill.card.timerStyle   // the foot of the pill is the progress line's
        color: pill.card.accent
        cornerRadius: pill.radius
    }
    // a notification with a "value" hint: its progress along the foot of the pill
    Rectangle {
        visible: pill.card.progress >= 0
        anchors { left: parent.left; bottom: parent.bottom; leftMargin: pill.radius; bottomMargin: 3 }
        width: Math.max(0, parent.width - 2 * pill.radius) * Math.max(0, pill.card.progress) / 100
        height: 2; radius: 1; color: pill.card.accent
        Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
    }

    RowLayout {
        anchors { fill: parent; leftMargin: pill.pad + 4; rightMargin: pill.pad }
        spacing: 8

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
            Layout.maximumWidth: pill.width * 0.3
        }
        Text {
            text: pill.card.hideText ? "Hidden while your screen is shared" : pill.card.notif ? pill.card.notif.summary : ""
            textFormat: Text.PlainText
            color: pill.card.cText
            font.pixelSize: pill.card.fontSize
            font.family: pill.card.fontFamily
            font.weight: Font.DemiBold
            elide: Text.ElideRight
            maximumLineCount: 1
            Layout.fillWidth: !bodyLine.visible
        }
        // the start of the text, as far as the line has room for it
        Text {
            id: bodyLine
            text: pill.card.notif && !pill.card.hideText ? pill.card.safeBody(pill.card.notif.body).replace(/<[^>]*>/g, " ").replace(/\s+/g, " ").trim() : ""
            visible: text !== ""
            textFormat: Text.PlainText
            color: pill.card.cSub
            font.pixelSize: pill.card.fontSize
            font.family: pill.card.fontFamily
            elide: Text.ElideRight
            maximumLineCount: 1
            Layout.fillWidth: true
        }
        // how many notifications this pill stands for
        Rectangle {
            visible: pill.card.stackCount > 1
            implicitWidth: Math.max(implicitHeight, countLabel.implicitWidth + 10)
            implicitHeight: countLabel.implicitHeight + 2
            radius: height / 2
            color: pill.card.accent
            Text {
                id: countLabel
                anchors.centerIn: parent
                text: pill.card.stackCount
                color: pill.card.cCard
                font.pixelSize: Math.max(6, pill.card.fontSize - 2)
                font.family: pill.card.fontFamily
                font.weight: Font.Bold
            }
            Accessible.name: pill.card.stackCount + " notifications in this stack"
        }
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
            visible: pill.viewAct !== null && pill.usable && !pill.card.hideText
            text: "View"
            onClicked: {
                if (pill.viewAct.view) pill.card.viewed()
                else { pill.viewAct.invoke(); pill.card.actionRan() }
                if (!pill.card.resident) pill.card.dismissed()
            }
        }
        // "click" mode: the whole pill opens the card, and this says so (it is not a button of its own)
        PillGlyph {
            visible: pill.expandOnClick && pill.usable
            kind: "down"
            color: pill.card.cSub
        }
        PillButton {
            id: closeBtn
            popup: pill.card
            visible: pill.usable
            glyph: "close"
            Accessible.name: "Close"
            onClicked: pill.card.dismissed()
        }
    }
}
