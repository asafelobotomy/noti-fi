import QtQuick

// One notification in the notification center: who sent it and when, its title and text, an unread dot in the group's colour,
// and its buttons while the app still holds it (`live`): View, then the app's own (NotifButtons.qml). A click marks it read; the × forgets it.
// The front of a closed app stack (stackCount > 1) has the others' edges peeking out below and "N more"; a click opens the stack
// and its × clears all of them (see CenterRows.qml).
Item {
    id: item
    required property var entry          // a history entry: { id, t, app, summary, body, zone, shown, why, read }
    required property color accent
    required property var theme
    required property real now
    property int hoverMs: 100            // how long a hover colour takes to change (Motion.fast)
    property var live: null              // the Notification while its app still holds it (see Kept.qml), else null
    property bool hideText: false        // the screen is being shared: no titles, text or buttons
    property bool current: false         // selected with the keyboard
    signal opened()
    signal removed()
    signal invoked(string key)
    signal viewed()
    property bool canOpenApp: false      // the daemon knows an app to bring forward or start for this one
    property int stackCount: 1           // >1: the front of a closed stack of this app's notifications
    property int stackUnread: 0
    property bool inStack: false         // listed in an opened stack, under its heading
    readonly property bool stacked: stackCount > 1
    readonly property real peek: stacked ? (stackCount > 2 ? 10 : 5) : 0

    readonly property var buttons: live && !hideText ? buttonList.list(live, canOpenApp) : []
    NotifButtons { id: buttonList }

    readonly property bool unread: stacked ? stackUnread > 0 : entry.read !== true
    readonly property string fontFamily: theme.fontFamily ?? ""
    readonly property int fontSize: theme.fontSize ?? 12

    function ago(ms) { return buttonList.ago(ms, now) }
    // history keeps the body as the app sent it (it may be markup): show it as plain text
    function plain(t) {
        return String(t || "").replace(/<[^>]*>/g, "").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, "\"").replace(/&amp;/g, "&").trim()
    }

    implicitHeight: col.implicitHeight + 16 + peek
    readonly property real cardRadius: Math.max(0, (theme.radius ?? 12) - 2)
    readonly property color cardColor: theme.button ?? "#272a36"
    Accessible.role: Accessible.Button
    Accessible.name: (unread ? "Unread: " : "") + entry.app + (hideText ? "" : ": " + entry.summary) + (stacked ? ", and " + (stackCount - 1) + " more" : "")

    // the edges of the notifications behind the front one, a little narrower each
    Repeater {
        model: item.stacked ? Math.min(2, item.stackCount - 1) : 0
        delegate: Rectangle {
            required property int index
            x: 8 * (index + 1); width: item.width - 16 * (index + 1)
            y: body.height - item.cardRadius + 5 * (index + 1); height: item.cardRadius + 1
            z: -1 - index
            radius: item.cardRadius
            color: Qt.darker(item.cardColor, 1.15 + 0.12 * index)
            border.width: 1; border.color: item.theme.border ?? "#2c2f3a"
        }
    }
    Rectangle {
        id: body
        width: parent.width; height: parent.height - item.peek
        radius: item.cardRadius
        color: hover.hovered ? (item.theme.buttonHover ?? "#323646") : item.cardColor
        Behavior on color { ColorAnimation { duration: item.hoverMs } }
        border.width: item.current ? 2 : 1
        border.color: item.current ? item.accent : item.unread ? Qt.rgba(item.accent.r, item.accent.g, item.accent.b, 0.55) : "transparent"
    }

    HoverHandler { id: hover }
    // uq-nav: Enter or Space on the selected row opens it (CenterNav.qml)
    TapHandler { onTapped: item.opened() }


    Column {
        id: col
        x: 14; y: 8
        width: parent.width - 14 - 30
        spacing: 2
        Row {
            spacing: 6
            width: parent.width
            Rectangle {
                visible: item.unread
                width: 7; height: 7; radius: 3.5
                anchors.verticalCenter: parent.verticalCenter
                color: item.accent
            }
            Text {
                width: parent.width - 13
                elide: Text.ElideRight
                text: (item.inStack ? "" : item.entry.app + "  ·  ") + item.ago(item.entry.t) + (item.stacked ? "  ·  " + (item.stackCount - 1) + " more" : "")
                      + (item.entry.shown === false ? "  ·  held (" + item.entry.why + ")" : "")
                textFormat: Text.PlainText      // app-supplied text: never rich text (it could load remote images)
                color: item.theme.subtext ?? "#b9bccb"
                font.family: item.fontFamily
                font.pixelSize: Math.max(6, item.fontSize - 1)
            }
        }
        Text {
            width: parent.width
            visible: text !== ""
            text: item.hideText ? "Hidden while your screen is shared" : item.plain(item.entry.summary)
            textFormat: Text.PlainText      // app-supplied text: never rich text (it could load remote images)
            elide: Text.ElideRight
            color: item.theme.text ?? "#f2f3f7"
            font.family: item.fontFamily
            font.pixelSize: item.fontSize + 1
            font.weight: item.unread ? Font.DemiBold : Font.Normal
        }
        Text {
            width: parent.width
            visible: text !== ""
            text: item.hideText ? "" : item.plain(item.entry.body)
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            textFormat: Text.PlainText
            color: item.theme.subtext ?? "#b9bccb"
            font.family: item.fontFamily
            font.pixelSize: item.fontSize
        }
        Flow {
            width: parent.width
            visible: item.buttons.length > 0 && !item.stacked
            spacing: 6
            topPadding: 4
            Repeater {
                model: item.buttons
                delegate: CenterButton {
                    required property var modelData
                    theme: item.theme; hoverMs: item.hoverMs
                    text: modelData.text
                    onClicked: modelData.view ? item.viewed() : item.invoked(modelData.identifier)
                }
            }
        }
    }

    PillGlyph {           // forget this one
        anchors { top: parent.top; right: parent.right; topMargin: 10; rightMargin: 10 }
        opacity: hover.hovered ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: item.hoverMs } }
        color: closeHover.hovered ? (item.theme.text ?? "#f2f3f7") : (item.theme.subtext ?? "#b9bccb")
        Accessible.role: Accessible.Button
        Accessible.name: item.stacked ? "Clear all " + item.stackCount + " from the list" : "Remove from the list"
        HoverHandler { id: closeHover }
        // uq-nav: Delete on the selected row removes it (CenterNav.qml)
        MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: item.removed() }   // keeps the click from the card
    }
}
