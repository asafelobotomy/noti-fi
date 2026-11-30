// One card of settings from the rules file (prefs.js): a row per setting. The file is followed (page.toml `watch`), so a change
// made in the app or by hand shows here, and a change here shows there. The rows are rebuilt only when their list changes (a
// group was added or renamed), so a row keeps its place and its focus while values come and go.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.uq.settings
import "logic.js" as Logic
import "prefs.js" as Prefs

SettingsCard {
    id: card

    property var host
    /// {id, title, icon, help, rows} from prefs.js.
    property var def
    /// Shows "Show samples": real sample popups for a few seconds, drawn with the settings as they are now.
    property bool samples: false
    property var rows: []

    function refresh() {
        const next = Prefs.rowsOf(card.def, card.host ? card.host.prefs.byKey : ({}));
        if (JSON.stringify(next) !== JSON.stringify(card.rows))
            card.rows = next;
    }

    title: card.def.title
    iconName: card.def.icon
    help: card.def.help
    Layout.fillWidth: true
    onHostChanged: card.refresh()
    Component.onCompleted: card.refresh()
    actions: [
        QQC2.Button {
            objectName: "samples-" + card.def.id
            visible: card.samples
            text: "Show samples"
            icon.name: "view-preview"
            enabled: !!card.host && card.host.ready && card.host.idle
            onClicked: card.host.change("preview", [], "Couldn't show sample popups", null, "preview-" + card.def.id)
        }
    ]

    Connections {
        target: card.host
        function onPrefsChanged() {
            card.refresh();
        }
    }
    Notice {
        readonly property var note: card.host ? card.host.noteFor("preview-" + card.def.id) : null
        summary: note ? note.message : ""
        detail: note ? note.detail : ""
        color: card.host ? card.host.errorColor() : "red"
        mutedColor: card.host ? card.host.mutedColor() : "gray"
        Layout.fillWidth: true
    }
    Repeater {
        model: card.rows

        PrefRow {
            required property var modelData
            required property int index
            host: card.host
            settingId: index === 0 ? card.def.id : ""
            def: modelData
            Layout.fillWidth: true
        }
    }
}
