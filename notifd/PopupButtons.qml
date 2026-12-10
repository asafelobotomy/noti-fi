import QtQuick

// A popup's buttons: "View", then the app's own (Reply, Pause ...; see NotifButtons.qml). A tap here is the button's, not the card's: the card checks `hovered`
// before dismissing, so pressing a button of a resident notification (a running copy's Pause) leaves it on screen.
Flow {
    id: row
    required property var popup          // the Popup: acts, active, resident, colours, font; viewed(), actionRan(), dismissed()
    readonly property bool hovered: hover.hovered
    spacing: 6
    HoverHandler { id: hover }
    Repeater {
        model: row.popup.acts
        delegate: Rectangle {
            id: btnRect
            required property var modelData
            radius: Math.max(0, (row.popup.theme.radius ?? 12) - 2)
            color: btn.hovered ? row.popup.cButtonHover : row.popup.cButton
            // a label too long for the row is cut short, and the button grows with the font: its words are never clipped
            implicitWidth: Math.min(btnLabel.implicitWidth + 20, row.width)
            implicitHeight: Math.max(26, btnLabel.implicitHeight + 10)
            HoverHandler { id: btn }
            TapHandler {
                enabled: row.popup.active
                onTapped: {
                    if (btnRect.modelData.view) row.popup.viewed()
                    else { btnRect.modelData.invoke(); row.popup.actionRan() }
                    if (!row.popup.resident) row.popup.dismissed()
                }
            }
            Accessible.role: Accessible.Button
            Accessible.name: btnLabel.text
            Text {
                id: btnLabel
                anchors.centerIn: parent
                width: Math.min(implicitWidth, btnRect.width - 20)
                elide: Text.ElideRight
                text: btnRect.modelData.text
                textFormat: Text.PlainText
                color: row.popup.cText
                font.pixelSize: row.popup.fontSize
                font.family: row.popup.fontFamily
            }
        }
    }
}
