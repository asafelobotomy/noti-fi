// A number setting: a box with arrows and its unit. A time is shown in seconds (the file holds milliseconds), in half-second steps.
// A change is sent a moment after the last press, so holding an arrow sends one change.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.uq.settings
import "prefs.js" as Prefs

RowLayout {
    id: number

    /// The PrefRow this is the control of.
    property var owner
    readonly property var def: number.owner.def
    readonly property bool time: number.def.kind === "seconds"
    /// The setting as the box counts it.
    readonly property int current: {
        const v = number.owner.value;
        if (typeof v !== "number")
            return 0;
        return number.time ? Prefs.secondsToSpin(v) : Math.round(v);
    }

    spacing: 6

    QQC2.SpinBox {
        id: box
        objectName: "number-" + number.def.key
        // from 0, not the setting's own lowest: the box takes each typed digit as a value, and a floor of 200 turned a typed 4 into 200
        from: 0
        to: number.time ? 600 : Math.max(number.def.to, number.current)
        stepSize: number.time ? 1 : number.def.step
        editable: true
        value: number.current
        validator: RegularExpressionValidator {
            regularExpression: number.time ? /[0-9]{0,3}([.,][0-9]?)?/ : /[0-9]{0,4}/
        }
        textFromValue: v => number.time ? Prefs.secondsText(v) : String(v)
        valueFromText: text => {
            if (!number.time)
                return parseInt(text) || 0;
            const n = Prefs.secondsFromText(text);
            return n < 0 ? number.current : n;
        }
        Accessible.name: number.def.label
        onValueModified: later.restart()
    }
    UqLabel {
        visible: text !== ""
        text: number.time ? "seconds" : (number.def.unit || "")
        opacity: 0.7
    }
    Timer {
        id: later
        interval: 700
        onTriggered: {
            const n = number.time ? box.value : Math.max(Math.min(number.def.from, number.current), box.value);
            box.value = Qt.binding(() => number.current);
            if (n === number.current)
                return;
            if (number.time)
                number.owner.send(Prefs.spinToSeconds(n), n * 500);
            else
                number.owner.send(String(n), n);
        }
    }
}
