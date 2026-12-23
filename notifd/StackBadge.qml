import QtQuick

// The marks of a collapsed stack on its front popup (card or pill): how many notifications it holds ("4+"), and, on the card,
// an X that puts the whole stack away. Closing a stack this way leaves its notifications unread in the notification list.
Row {
    id: badge
    required property var front          // the Popup in front of the stack
    property bool withClose: true        // the pill has its own close button, which does the same on a stack
    readonly property bool hovered: closeBtn.visible && closeBtn.hovered
    visible: front.stackCount > 1 && !front.stackExpanded     // an opened stack's header has the count
    spacing: 4

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        implicitWidth: Math.max(implicitHeight, countLabel.implicitWidth + 12)
        implicitHeight: countLabel.implicitHeight + 4
        radius: height / 2
        color: badge.front.accent
        Text {
            id: countLabel
            anchors.centerIn: parent
            textFormat: Text.PlainText
            text: badge.front.stackCount + "+"
            color: badge.front.cCard
            font.pixelSize: Math.max(6, badge.front.fontSize - 1)
            font.family: badge.front.fontFamily
            font.weight: Font.Bold
        }
        Accessible.name: badge.front.stackCount + " notifications in this stack"
    }
    PillButton {
        id: closeBtn
        objectName: "stackClose"
        anchors.verticalCenter: parent.verticalCenter
        visible: badge.withClose && !badge.front.clickThrough; enabled: badge.front.active
        popup: badge.front; small: true; glyph: "close"
        Accessible.name: "Close all " + badge.front.stackCount + " (they stay unread)"
        onClicked: badge.front.stackClosed()
    }
}
