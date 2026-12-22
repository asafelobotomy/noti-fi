// One setting of the rules file, with the control that fits it (prefs.js `kind`): a switch, a list of named choices, a number box,
// a slider, a colour with its swatch, tick boxes, or a field. Under it: what it means, and the daemon's own refusal if it turned
// a change down. Reset shows only while the file sets it. The page follows the file, so after a change the row shows what was
// written; until that read arrives the row shows what was chosen (`pending`), and a refused change puts it back.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.uq.settings
import "logic.js" as Logic
import "prefs.js" as Prefs

ColumnLayout {
    id: row

    property var host
    /// {key, label, kind, hint, ...} from prefs.js.
    property var def
    /// The [[setting]] id this row answers Settings search with (the first row of a card).
    property string settingId: ""
    /// The name Settings knows the row by when it marks a changed setting.
    readonly property string changedKey: row.def.key
    readonly property var pref: row.host ? row.host.pref(row.def.key) : null
    readonly property var byKey: row.host ? row.host.prefs.byKey : ({})
    readonly property var zones: row.host && row.host.settings.ok ? row.host.settings.zones : []
    readonly property bool usable: !!row.pref && !!row.host && row.host.known && row.host.idle && Prefs.met(row.def, row.byKey)
    /// What was just chosen, until the file is read again (undefined = nothing is on its way).
    property var pending: undefined
    readonly property var theme: row.host && row.host.ctx ? row.host.ctx.theme : null
    /// uQ's theme's value, while the file leaves this setting to the theme (undefined otherwise).
    readonly property var themed: Prefs.fromTheme(row.pref, row.byKey, row.theme)
    readonly property var value: row.pending !== undefined ? row.pending : row.themed !== undefined ? row.themed : (row.pref ? row.pref.value : undefined)
    readonly property string hint: row.def.hint || ""
    readonly property string shown: row.pref ? Logic.prefText({ type: row.pref.type, value: row.value }) : ""
    readonly property var note: row.host ? row.host.noteFor(row.def.key) : null

    /// Send `text` for this setting; the row shows `chosen` (the value as the file will hold it) meanwhile.
    function send(text, chosen) {
        if (!row.host.setPref(row.def.key, text))
            return false;
        row.pending = chosen;
        settle.restart();
        return true;
    }
    function reset() {
        row.host.resetPref(row.def.key);
        const rest = Prefs.follows((row.byKey["theme.tokens"] || {}).value) ? Prefs.themeValue(row.def.key, row.theme) : undefined;
        row.pending = rest !== undefined ? rest : row.pref["default"];
        settle.restart();
    }

    onPrefChanged: row.pending = undefined
    onNoteChanged: if (row.note) row.pending = undefined
    // a change that never came back (the page was busy, say) must not leave the row showing it
    Timer {
        id: settle
        interval: 4000
        onTriggered: row.pending = undefined
    }

    spacing: 2

    SettingRow {
        id: line
        settingId: row.settingId
        label: row.def.label
        iconName: row.def.icon || ""
        highlight: row.host ? row.host.highlight : ""
        enabled: row.usable
        Layout.fillWidth: true

        Loader {
            sourceComponent: {
                switch (row.def.kind) {
                case "switch":
                case "follow":
                    return switchControl;
                case "choice":
                case "group":
                case "screen":
                    return choiceControl;
                case "number":
                case "seconds":
                    return numberControl;
                case "percent":
                    return percentControl;
                case "color":
                    return colorControl;
                case "timer":
                    return timerControl;
                default:
                    return textControl;
                }
            }
        }
        QQC2.ToolButton {
            objectName: "reset-" + row.def.key
            icon.name: "edit-undo"
            text: "Reset"
            display: QQC2.AbstractButton.IconOnly
            // always takes its room, so a row's control stays put when Reset comes and goes; a uQ that marks changed
            // settings has its own button on a marked row
            readonly property bool wanted: line.marked !== true && Prefs.resettable(row.def, row.pref, row.byKey, row.theme)
            opacity: wanted ? 1 : 0
            enabled: wanted
            Accessible.ignored: !wanted
            onClicked: row.reset()
            QQC2.ToolTip.text: "Reset"
            QQC2.ToolTip.visible: hovered && wanted
            QQC2.ToolTip.delay: 600
        }
    }
    UqLabel {
        objectName: "hint-" + row.def.key
        visible: row.hint !== ""
        text: row.hint
        opacity: 0.7
        wrapMode: Text.Wrap
        // under the label, which starts after the row's icon column
        Layout.leftMargin: 34
        Layout.fillWidth: true
    }
    Notice {
        summary: row.note ? row.note.message : ""
        detail: row.note ? row.note.detail : ""
        color: row.host ? row.host.errorColor() : "red"
        mutedColor: row.host ? row.host.mutedColor() : "gray"
        Layout.leftMargin: 34
        Layout.fillWidth: true
    }

    Component {
        id: switchControl

        QQC2.Switch {
            readonly property bool on: row.def.kind === "follow" ? Prefs.follows(row.value) : row.value === true
            objectName: "switch-" + row.def.key
            checked: on
            Accessible.name: row.def.label
            onToggled: {
                const want = checked;
                checked = Qt.binding(() => on);
                if (row.def.kind === "follow")
                    row.send(want ? "auto" : "off", want ? "auto" : "off");
                else
                    row.send(Logic.boolWord(want), want);
            }
        }
    }
    Component {
        id: choiceControl

        UqComboBox {
            readonly property var values: Prefs.choiceValues(row.def, row.pref, row.zones)
            readonly property int at: values.indexOf(row.value)
            objectName: "choice-" + row.def.key
            model: Prefs.choiceTexts(row.def, row.pref, row.zones)
            currentIndex: at
            Accessible.name: row.def.label
            onActivated: index => {
                const v = values[index];
                if (v === "")
                    row.reset();
                else if (v !== row.value)
                    row.send(v, v);
                currentIndex = Qt.binding(() => at);
            }
        }
    }
    Component {
        id: numberControl

        PrefNumber {
            owner: row
        }
    }
    Component {
        id: percentControl

        RowLayout {
            spacing: 8

            QQC2.Slider {
                id: slider
                objectName: "slider-" + row.def.key
                from: 10
                to: 100
                stepSize: 5
                value: Prefs.percentOf(row.value)
                implicitWidth: 160
                Accessible.name: row.def.label
                onMoved: moved.restart()
            }
            UqLabel {
                text: Math.round(slider.value) + "%"
                horizontalAlignment: Text.AlignRight
                Layout.minimumWidth: 40
            }
            Timer {
                id: moved
                interval: 400
                onTriggered: {
                    const p = Math.round(slider.value);
                    slider.value = Qt.binding(() => Prefs.percentOf(row.value));
                    if (p !== Prefs.percentOf(row.value))
                        row.send(Prefs.percentToValue(p), p / 100);
                }
            }
        }
    }
    Component {
        id: colorControl

        PrefColor {
            owner: row
        }
    }
    Component {
        id: timerControl

        RowLayout {
            spacing: 8

            Repeater {
                model: Prefs.TIMERS

                QQC2.CheckBox {
                    required property var modelData
                    readonly property bool on: Prefs.timerHas(row.value, modelData.id)
                    objectName: "timer-" + modelData.id
                    text: modelData.label
                    checked: on
                    onToggled: {
                        const next = Prefs.timerWith(row.value, modelData.id, checked);
                        checked = Qt.binding(() => on);
                        row.send(next, next);
                    }
                }
            }
        }
    }
    Component {
        id: textControl

        QQC2.TextField {
            id: field
            objectName: "field-" + row.def.key
            text: row.shown
            placeholderText: Logic.prefDefaultText(row.pref)
            implicitWidth: 200
            Accessible.name: row.def.label
            onEditingFinished: {
                const typed = field.text;
                field.text = Qt.binding(() => row.shown);
                if (typed === row.shown)
                    return;
                if (typed.trim() === "")
                    row.reset();
                else
                    row.send(typed, typed.trim());
            }
        }
    }
}
