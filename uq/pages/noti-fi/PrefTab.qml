// A tab of settings cards from prefs.js (Popups, Appearance).
import QtQuick
import QtQuick.Layouts
import org.uq.settings

SettingsTab {
    id: tab

    property var host
    /// The cards: a list from prefs.js.
    property var cards: []
    /// The ids of the cards that offer "Show samples".
    property var sampleCards: []

    ErrorCard {
        title: "Couldn't read noti-fi's preferences"
        detail: tab.host ? tab.host.prefs.detail || tab.host.prefs.message : ""
        visible: !!tab.host && !tab.host.prefs.ok && tab.host.openedWith !== null
        Layout.fillWidth: true
    }
    Repeater {
        model: tab.cards

        PrefCard {
            required property var modelData
            host: tab.host
            def: modelData
            samples: tab.sampleCards.indexOf(modelData.id) >= 0
        }
    }
}
