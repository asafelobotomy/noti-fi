// A colour setting: a swatch that opens the colour picker, and the #hex value to type or paste.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Dialogs
import QtQuick.Layouts
import "prefs.js" as Prefs

RowLayout {
    id: colour

    /// The PrefRow this is the control of.
    property var owner
    readonly property string hex: Prefs.swatch(field.text)

    /// "#rrggbb" for a colour the picker hands back.
    function name(c) {
        const part = v => ("0" + Math.round(v * 255).toString(16)).slice(-2);
        return "#" + part(c.r) + part(c.g) + part(c.b);
    }

    spacing: 6

    QQC2.AbstractButton {
        id: swatch
        objectName: "swatch-" + colour.owner.def.key
        implicitWidth: field.implicitHeight
        implicitHeight: field.implicitHeight
        Accessible.name: "Choose a colour for " + colour.owner.def.label
        onClicked: {
            if (colour.hex !== "")
                picker.selectedColor = colour.hex;
            picker.open();
        }
        background: Rectangle {
            radius: 4
            color: colour.hex !== "" ? colour.hex : "transparent"
            border.width: swatch.visualFocus || swatch.hovered ? 2 : 1
            border.color: swatch.palette.buttonText
            opacity: swatch.enabled ? 1 : 0.5
        }
    }
    QQC2.TextField {
        id: field
        objectName: "field-" + colour.owner.def.key
        text: colour.owner.shown
        implicitWidth: 110
        maximumLength: 9
        Accessible.name: colour.owner.def.label
        onEditingFinished: {
            const typed = field.text.trim();
            field.text = Qt.binding(() => colour.owner.shown);
            if (typed === colour.owner.shown)
                return;
            if (typed === "")
                colour.owner.reset();
            else
                colour.owner.send(typed, typed);
        }
    }
    ColorDialog {
        id: picker
        title: "Choose a colour"
        onAccepted: {
            const chosen = colour.name(picker.selectedColor);
            if (chosen !== colour.owner.shown)
                colour.owner.send(chosen, chosen);
        }
    }
}
