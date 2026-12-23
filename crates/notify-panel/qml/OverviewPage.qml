import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import "Json.js" as Json
import "Safe.js" as Safe

Kirigami.ScrollablePage {
    id: page
    // in a wide window the content keeps a readable width, centred, instead of stretching labels and their controls apart
    leftPadding: Math.max(Kirigami.Units.largeSpacing, (width - Kirigami.Units.gridUnit * 48) / 2)
    rightPadding: leftPadding
    title: "Overview"
    property var model
    readonly property bool online: model !== undefined && model !== null && model.connected === true
    property var ui
    signal openPage(string name)

    // what the user actually sees (read by the headless tests)
    readonly property var uiState: ({
        page: "overview",
        banner: banner.visible ? banner.text : "",
        subtitle: holdLabel.text,
        switchOn: dndSwitch.checked,
        focus: page.model ? page.model.focusMode : "",
        focusModes: page.focusModes.length,
        zones: zoneRepeater.count
    })

    readonly property var focusModes: Json.parse(page.model ? page.model.focusModesJson : "[]", [])
    readonly property var zones: Json.parse(page.model ? page.model.zonesJson : "[]", [])

    ColumnLayout {
        spacing: Kirigami.Units.largeSpacing

        Kirigami.InlineMessage {
            id: banner
            Layout.fillWidth: true
            visible: page.model !== undefined && page.model !== null && page.model.state !== "connected" && page.model.state !== "connecting"
            type: page.model && page.model.state === "lost" ? Kirigami.MessageType.Warning : Kirigami.MessageType.Error
            text: page.model ? Safe.label(page.model.stateMessage) : ""
            actions: [UqCopyAction { copyText: page.model ? page.model.stateMessage : "" }]
            showCloseButton: false
        }

        Kirigami.InlineMessage {
            Layout.fillWidth: true
            visible: page.model !== undefined && page.model !== null && page.model.updateState === "available"
            type: Kirigami.MessageType.Information
            text: page.model ? Safe.label(page.model.updateMessage) : ""
            showCloseButton: true
            actions: [ Kirigami.Action { text: "Update…"; onTriggered: page.openPage("general") } ]
        }

        Kirigami.AbstractCard {
            Layout.fillWidth: true
            contentItem: RowLayout {
                spacing: Kirigami.Units.largeSpacing
                Kirigami.Icon {
                    source: page.model && page.model.dnd ? "notifications-disabled" : "notifications"
                    Layout.preferredWidth: Kirigami.Units.iconSizes.large
                    Layout.preferredHeight: Kirigami.Units.iconSizes.large
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    Kirigami.Heading { level: 2; text: "Do Not Disturb" }
                    QQC2.Label {
                        id: holdLabel
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        opacity: 0.7
                        textFormat: Text.PlainText
                        text: page.model ? page.model.holdText : "Not connected"
                    }
                }
                QQC2.Switch {
                    id: dndSwitch
                    enabled: page.online
                    checked: page.model ? page.model.dnd : false
                    onToggled: {
                        page.model.setDoNotDisturb(checked)
                        checked = Qt.binding(() => page.model ? page.model.dnd : false)   // follow the daemon, not the click
                    }
                    Accessible.name: "Do Not Disturb"
                }
            }
        }

        // Focus mode (like Apple's): while on, only notifications that are important enough (or allowed by name) are shown
        Kirigami.AbstractCard {
            Layout.fillWidth: true
            contentItem: RowLayout {
                spacing: Kirigami.Units.largeSpacing
                Kirigami.Icon {
                    source: page.model && page.model.focusMode !== "" ? "face-glasses" : "view-visible"
                    Layout.preferredWidth: Kirigami.Units.iconSizes.large
                    Layout.preferredHeight: Kirigami.Units.iconSizes.large
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    Kirigami.Heading { level: 2; text: "Focus" }
                    QQC2.Label {
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        opacity: 0.7
                        textFormat: Text.PlainText
                        text: page.model && page.model.focusMode !== ""
                            ? "On: only notifications that are important enough, or allowed by name, are shown. The rest wait in History."
                            : "Off. Choose a mode to let only important notifications through."
                    }
                }
                QQC2.ComboBox {
                    id: focusBox
                    enabled: page.online
                    model: ["Off"].concat(page.focusModes.map(m => m.label))
                    currentIndex: {
                        const cur = page.model ? page.model.focusMode : ""
                        for (let i = 0; i < page.focusModes.length; i++) if (page.focusModes[i].name === cur) return i + 1
                        return 0
                    }
                    onActivated: index => {
                        page.model.setFocus(index === 0 ? "off" : page.focusModes[index - 1].name)
                    }
                    Accessible.name: "Focus mode"
                }
            }
        }

        Kirigami.Heading { Layout.topMargin: Kirigami.Units.largeSpacing; level: 3; text: "Groups" }

        Repeater {
            id: zoneRepeater
            model: page.zones
            delegate: Kirigami.AbstractCard {
                required property var modelData
                Layout.fillWidth: true
                contentItem: RowLayout {
                    spacing: Kirigami.Units.largeSpacing
                    Rectangle {
                        Layout.preferredWidth: Kirigami.Units.gridUnit * 0.8
                        Layout.preferredHeight: Kirigami.Units.gridUnit * 0.8
                        radius: width / 2
                        color: modelData.accent
                    }
                    QQC2.Label { Layout.fillWidth: true; textFormat: Text.PlainText; text: modelData.label; font.bold: true }
                    QQC2.Label {
                        opacity: 0.7
                        textFormat: Text.PlainText
                        text: modelData.count === 1 ? "1 popup" : modelData.count + " popups"
                        visible: modelData.count > 0
                    }
                    QQC2.Label { textFormat: Text.PlainText; text: "Mute"; opacity: 0.7 }
                    QQC2.Switch {
                        enabled: page.online
                        checked: modelData.muted
                        onToggled: page.model.setZoneMuted(modelData.name, checked)
                        Accessible.name: "Mute " + modelData.label
                    }
                }
            }
        }

        QQC2.Label {
            Layout.topMargin: Kirigami.Units.largeSpacing
            opacity: 0.7
            visible: page.online
            textFormat: Text.PlainText
            text: (page.model ? page.model.active : 0) + " on screen" + (page.model && page.model.queued > 0 ? ", " + page.model.queued + " waiting" : "")
                  + "   ·   notifd " + (page.model ? page.model.daemonVersion : "")
        }
    }
}
