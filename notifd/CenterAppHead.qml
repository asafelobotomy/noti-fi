import QtQuick

// The heading of an opened app stack in the notification list (as in macOS's Notification Center): the app, how many, then
// "Show less", which closes the stack again, and "Clear", which takes all of them off the list.
Item {
    id: head
    required property var row            // { app, count, stackKey, entries } (see CenterRows.qml)
    required property var theme
    property bool current: false         // selected with the keyboard: Enter closes the stack
    property int hoverMs: 100            // how long a hover colour takes to change (Motion.fast)
    signal collapse()
    signal clear()

    implicitHeight: 30
    Text {
        anchors { left: parent.left; leftMargin: 4; right: buttons.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
        text: (head.row.app || "Notifications") + "  ·  " + head.row.count
        textFormat: Text.PlainText      // app-supplied text: never rich text (it could load remote images)
        elide: Text.ElideRight
        color: head.current ? (head.theme.text ?? "#f2f3f7") : (head.theme.subtext ?? "#b9bccb")
        font.family: head.theme.fontFamily ?? ""
        font.pixelSize: head.theme.fontSize ?? 12
        font.weight: Font.DemiBold
    }
    Row {
        id: buttons
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        spacing: 6
        CenterButton { theme: head.theme; hoverMs: head.hoverMs; text: "Show less"; onClicked: head.collapse() }
        CenterButton { theme: head.theme; hoverMs: head.hoverMs; text: "Clear"; Accessible.name: "Clear all " + head.row.count + " from " + head.row.app; onClicked: head.clear() }
    }
}
