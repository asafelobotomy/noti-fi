import QtQuick

// A small button on a pill, or in a card's top row (Pin, Show less): a word or a drawn mark (close, up, down). A tap here is the
// button's own: the pill and the card check `hovered` before they act on a click.
Rectangle {
    id: btn
    required property var popup          // the Popup: colours, font, controlRadius
    property string text: ""
    property string glyph: ""            // "close", "up" or "down" instead of a word
    property bool small: false           // the size of the card's Pin
    property bool on: false              // a switched-on state (Pinned): filled with the accent
    readonly property bool hovered: hover.hovered
    signal clicked()

    implicitHeight: small ? label.implicitHeight + 4 : Math.round(popup.fontSize * 1.5) + 6
    implicitWidth: glyph !== "" ? Math.max(implicitHeight, 18) : label.implicitWidth + (small ? 12 : 16)
    radius: Math.min(height / 2, popup.controlRadius)
    color: on ? popup.accent : (hover.hovered ? popup.cButtonHover : popup.cButton)
    Behavior on color { ColorAnimation { duration: btn.popup.hoverMs ?? 100 } }
    HoverHandler { id: hover }
    // uq-nav: Pin and Show less only change a popup on screen; the centre keeps every notification without them
    TapHandler { onTapped: btn.clicked() }
    Accessible.role: Accessible.Button
    Accessible.name: btn.text

    Text {
        id: label
        visible: btn.glyph === ""
        anchors.centerIn: parent
        text: btn.text
        textFormat: Text.PlainText
        color: btn.on ? btn.popup.cCard : btn.popup.cText
        font.pixelSize: Math.max(6, btn.popup.fontSize - (btn.small ? 2 : 1))
        font.family: btn.popup.fontFamily
        font.weight: Font.DemiBold
    }
    PillGlyph {
        visible: btn.glyph !== ""
        anchors.centerIn: parent
        kind: btn.glyph
        color: btn.popup.cText
    }
}
