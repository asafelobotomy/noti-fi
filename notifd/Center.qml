pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland

// The notification center: recent notifications by group, opened from the tray icon (or `notify center`), in the corner set by
// center.anchor. Each group is listed under its own heading in its colour, and folds away with a click on the heading. Within a
// group each app's notifications are a stack, as in macOS: a click opens it, and its heading has Show less and Clear (CenterRows.qml).
// "Mark all read" and "Clear all" act on the whole history. Escape, or a click anywhere else, closes it.
Scope {
    id: center
    required property var shell          // centerOpen, cfg, history, api

    readonly property bool open: shell.centerOpen
    readonly property var cfg: shell.cfg
    readonly property var theme: cfg.theme
    readonly property string corner: (cfg.center && cfg.center.anchor) || "bottom-right"
    readonly property var screenObj: shell.screens.popups
    property var folded: ({})            // group -> true while it is folded away
    property var openStacks: ({})        // an app's stack (CenterRows.stackKey) -> true while it is opened
    property real now: Date.now()
    Timer { interval: 30000; repeat: true; running: center.open; triggeredOnStart: true; onTriggered: center.now = Date.now() }
    onOpenChanged: { if (!open) { folded = ({}); openStacks = ({}) } list.currentIndex = -1; if (open) panel.forceActiveFocus() }

    function close() { shell.api.center("close") }
    // the keyboard (see CenterNav.qml): move the selection, or act on the selected row
    readonly property CenterNav nav: CenterNav {}
    function key(event) {
        if (!panel.activeFocus) return       // Tab is on a header button: keys belong to it, not to a selection you cannot see
        const d = nav.moveBy(event.key)
        if (d !== 0) {
            list.currentIndex = nav.step(list.count, list.currentIndex, d)
            list.positionViewAtIndex(list.currentIndex, ListView.Contain)
            event.accepted = true
            return
        }
        const i = list.currentIndex, row = i >= 0 ? rows[i] : null
        const card = list.currentItem && list.currentItem.item
        const a = nav.action(row, event.key)
        if (a.what === "") return
        event.accepted = true
        if (a.what === "fold") toggleFold(row.zone)
        else if (a.what === "stack") toggleStack(row.stackKey)
        else if (a.what === "open") open_(row.entry)
        else if (a.what === "clear") clearStack(row.entries)
        else if (a.what === "remove") { if (row.stackCount > 1) clearStack(row.entries); else shell.api.removeHistory(row.entry.id, row.entry.t) }
        else if (a.what === "play") { Qt.openUrlExternally(row.entry.media); shell.api.markRead([row.entry.id]); close() }
        else if (a.what === "button" && card && a.n < card.buttons.length) { const b = card.buttons[a.n]; if (b.view) view(row.entry.id); else press(row.entry.id, b.identifier) }
    }
    // press a notification's button and close the list; its app may have closed it a moment ago (then just mark it read)
    function press(id, key) {
        try { shell.api.invoke(id, key) } catch (e) { shell.api.markRead([id]) }
        close()
    }
    // "View" of a notification: go to its source and close the list
    function view(id) {
        try { shell.api.view(id) } catch (e) { shell.api.markRead([id]) }
        close()
    }
    // a click on a notification marks it read and nothing more (as a click on a popup only closes it): "View" is the way to its source
    function open_(entry) { shell.api.markRead([entry.id]) }
    function accent(z) { return (cfg.zones[z] && cfg.zones[z].accent) || "#60a5fa" }
    function label(z) { return (cfg.zones[z] && cfg.zones[z].label) || z }
    function toggleFold(z) { const f = Object.assign({}, folded); if (f[z]) delete f[z]; else f[z] = true; folded = f }
    function toggleStack(k) { const o = Object.assign({}, openStacks); if (o[k]) delete o[k]; else o[k] = true; openStacks = o }
    // Clear on an app's heading: all of that app's notifications in the group leave the list
    function clearStack(entries) { for (const h of entries) shell.api.removeHistory(h.id, h.t) }

    // what the list shows: group headings, then each app's stack (see CenterRows.qml)
    readonly property CenterRows rowMaker: CenterRows {}
    readonly property var rows: rowMaker.build(shell.history, cfg.zones, folded, openStacks)
    readonly property int unread: shell.api.unread.all

    // a click outside the list closes it
    PanelWindow {
        visible: center.open
        screen: center.screenObj
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "notifd-center-backdrop"
        color: "transparent"
        // uq-nav: Escape closes the list too (Keys.onEscapePressed on the panel)
        MouseArea { anchors.fill: parent; onClicked: center.close() }
    }

    PanelWindow {
        id: win
        visible: center.open
        screen: center.screenObj
        anchors { top: center.corner.startsWith("top"); bottom: center.corner.startsWith("bottom"); left: center.corner.endsWith("left"); right: center.corner.endsWith("right") }
        margins { top: 8; bottom: 8; left: 8; right: 8 }
        exclusionMode: ExclusionMode.Normal   // stays clear of the taskbar
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "notifd-center"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        color: "transparent"
        implicitWidth: 420
        implicitHeight: Math.min(head.height + 34 + list.contentHeight + (empty.visible ? empty.height : 0), (screen ? screen.height : 1080) * 0.7)

        Rectangle {
            anchors.fill: parent
            radius: center.theme.radius ?? 12
            color: center.theme.card ?? "#1d1f27"
            border.width: 1
            border.color: center.theme.border ?? "#2c2f3a"
            id: panel
            focus: true
            Keys.onEscapePressed: center.close()
            Keys.onPressed: event => center.key(event)

            Row {
                id: head
                x: 12; y: 12
                width: parent.width - 24
                height: 30
                spacing: 8
                Column {
                    width: parent.width - markBtn.width - clearBtn.width - 16
                    anchors.verticalCenter: parent.verticalCenter
                    Text {
                        text: "Notifications"
                        color: center.theme.text ?? "#f2f3f7"
                        font.family: center.theme.fontFamily ?? ""
                        font.pixelSize: (center.theme.fontSize ?? 12) + 3
                        font.weight: Font.DemiBold
                    }
                    Text {
                        text: center.unread > 0 ? center.unread + " unread" : (center.shell.history.length > 0 ? "All read" : "")
                        visible: text !== ""
                        color: center.theme.subtext ?? "#b9bccb"
                        font.family: center.theme.fontFamily ?? ""
                        font.pixelSize: Math.max(6, (center.theme.fontSize ?? 12) - 1)
                    }
                }
                CenterButton { id: markBtn; activeFocusOnTab: true; anchors.verticalCenter: parent.verticalCenter; theme: center.theme; text: "Mark all read"; enabled: center.unread > 0; onClicked: center.shell.api.markRead(null) }
                CenterButton { id: clearBtn; activeFocusOnTab: true; anchors.verticalCenter: parent.verticalCenter; theme: center.theme; text: "Clear all"; enabled: center.shell.history.length > 0; onClicked: center.shell.api.clearHistory() }
            }

            Text {
                id: empty
                visible: center.shell.history.length === 0
                anchors { top: head.bottom; topMargin: 18; horizontalCenter: parent.horizontalCenter }
                height: 40
                text: "No notifications"
                color: center.theme.subtext ?? "#b9bccb"
                font.family: center.theme.fontFamily ?? ""
                font.pixelSize: center.theme.fontSize ?? 12
            }

            ListView {
                id: list
                anchors { top: head.bottom; topMargin: 10; left: parent.left; right: parent.right; bottom: parent.bottom; margins: 12; bottomMargin: 12 }
                clip: true
                spacing: 6
                boundsBehavior: Flickable.StopAtBounds
                model: center.rows
                currentIndex: -1
                highlightFollowsCurrentItem: false
                delegate: Loader {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool current: ListView.isCurrentItem && panel.activeFocus
                    width: ListView.view.width
                    sourceComponent: modelData.kind === "group" ? groupHead : modelData.kind === "app" ? appHead : itemCard
                    Component {
                        id: appHead
                        CenterAppHead {
                            row: row.modelData; theme: center.theme; current: row.current
                            onCollapse: center.toggleStack(row.modelData.stackKey)
                            onClear: center.clearStack(row.modelData.entries)
                        }
                    }
                    Component {
                        id: groupHead
                        Item {
                            implicitHeight: 26
                            HoverHandler { id: gh }
                            // uq-nav: Enter or Space on the selected heading folds it (CenterNav.qml)
                            TapHandler { onTapped: center.toggleFold(row.modelData.zone) }
                            Row {
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 7
                                Rectangle { width: 10; height: 10; radius: 5; color: center.accent(row.modelData.zone); anchors.verticalCenter: parent.verticalCenter }
                                Text {
                                    text: center.label(row.modelData.zone) + "  " + row.modelData.count + (row.modelData.unread > 0 ? "  (" + row.modelData.unread + " unread)" : "")
                                    textFormat: Text.PlainText      // app-supplied text: never rich text (it could load remote images)
                                    color: gh.hovered || row.current ? (center.theme.text ?? "#f2f3f7") : (center.theme.subtext ?? "#b9bccb")
                                    font.family: center.theme.fontFamily ?? ""
                                    font.pixelSize: center.theme.fontSize ?? 12
                                    font.weight: Font.DemiBold
                                }
                                Text {
                                    text: center.folded[row.modelData.zone] ? "▸ show" : "▾"
                                    color: center.theme.subtext ?? "#b9bccb"
                                    font.pixelSize: Math.max(6, (center.theme.fontSize ?? 12) - 1)
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }
                        }
                    }
                    Component {
                        id: itemCard
                        Item {
                          implicitHeight: card.implicitHeight
                          CenterItem {
                            id: card
                            width: parent.width; height: parent.height
                            entry: row.modelData.entry
                            accent: center.accent(row.modelData.zone)
                            theme: center.theme
                            now: center.now
                            stackCount: row.modelData.stackCount
                            stackUnread: row.modelData.unread ?? 0
                            inStack: row.modelData.inStack === true
                            live: { center.shell.kept.rev; return center.shell.kept.live(row.modelData.entry) }
                            hideText: center.shell.sharing
                            current: row.current
                            canOpenApp: live !== null && center.shell.focusApp.hasApp(live)
                            onOpened: row.modelData.stackCount > 1 ? center.toggleStack(row.modelData.stackKey) : center.open_(row.modelData.entry)
                            onViewed: center.view(row.modelData.entry.id)
                            onInvoked: key => center.press(row.modelData.entry.id, key)
                            onRemoved: row.modelData.stackCount > 1 ? center.clearStack(row.modelData.entries) : center.shell.api.removeHistory(row.modelData.entry.id, row.modelData.entry.t)
                          }
                        }
                    }
                }
            }
        }
    }
}
