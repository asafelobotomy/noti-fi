pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Templates as T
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
    readonly property var motion: shell.motion
    Ease { id: fade }                    // 0 to 1 as it opens (uQ's popup motion: it fades in and grows a little out of its corner)
    onOpenChanged: {
        list.currentIndex = -1
        if (open) { list.positionViewAtBeginning(); panel.forceActiveFocus(); fade.glide(1, motion.base) } else fade.glide(0, motion.fast, Easing.InCubic)
    }
    Connections { target: fade; function onValueChanged() { if (fade.value === 0 && !center.open) { center.folded = ({}); center.openStacks = ({}) } } }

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
        const i = list.currentIndex, next = () => { list.currentIndex = Math.min(i, list.count - 1) }      // what takes the place of a row that goes
        const row = i >= 0 ? rows[i] : null
        const card = list.currentItem && list.currentItem.item
        const a = nav.action(row, event.key)
        if (a.what === "") return
        event.accepted = true
        if (a.what === "fold") toggleFold(row.zone)
        else if (a.what === "stack") toggleStack(row.stackKey)
        else if (a.what === "open") open_(row.entry)
        else if (a.what === "clear") { clearStack(row.entries); next() }
        else if (a.what === "remove") { if (row.stackCount > 1) clearStack(row.entries); else shell.api.removeHistory(row.entry.id, row.entry.t); next() }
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
    function toggleStack(k) { const o = Object.assign({}, openStacks); if (o[k]) delete o[k]; else o[k] = true
        const at = list.currentIndex >= 0 && rows[list.currentIndex] ? rows[list.currentIndex].stackKey === k : false
        openStacks = o
        // the selection stays on the stack: on its heading once it is open, on its front once it is closed
        if (at) { list.currentIndex = rows.findIndex(r => r.stackKey === k); list.positionViewAtIndex(list.currentIndex, ListView.Contain) }
    }
    // Clear on an app's heading: all of that app's notifications in the group leave the list
    function clearStack(entries) { for (const h of entries) shell.api.removeHistory(h.id, h.t) }

    // what the list shows: group headings, then each app's stack (see CenterRows.qml)
    readonly property CenterRows rowMaker: CenterRows {}
    readonly property var rows: rowMaker.build(shell.history, cfg.zones, folded, openStacks)
    readonly property var byKey: { const o = {}; for (const r of rows) o[r.key] = r; return o }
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
        visible: center.open || fade.value > 0
        screen: center.screenObj
        anchors { top: center.corner.startsWith("top"); bottom: center.corner.startsWith("bottom"); left: center.corner.endsWith("left"); right: center.corner.endsWith("right") }
        margins { top: 8; bottom: 8; left: 8; right: 8 }
        exclusionMode: ExclusionMode.Normal   // stays clear of the taskbar
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "notifd-center"
        WlrLayershell.keyboardFocus: center.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        color: "transparent"
        implicitWidth: 420
        // The window always has the list's greatest height and the panel in it grows and shrinks: resizing a window with every change
        // made the list jump. Clicks beside the panel go to the window below, which closes the list.
        implicitHeight: (screen ? screen.height : 1080) * 0.7
        mask: Region { item: panel }

        Rectangle {
            id: panel
            width: parent.width
            readonly property real wantH: Math.min(head.height + 34 + list.contentHeight + (empty.visible ? empty.height : 0), win.height)
            property bool settled: false        // it opens at its full height, and glides to another only while it is open
            onWantHChanged: if (settled && center.open) tall.glide(wantH, center.motion.slow); else tall.snap(wantH)
            Connections { target: fade; function onDone() { panel.settled = fade.value === 1 } }
            Ease { id: tall }
            Component.onCompleted: tall.snap(wantH)
            height: tall.value
            y: center.corner.startsWith("top") ? 0 : win.height - height
            opacity: fade.value
            scale: 0.96 + 0.04 * fade.value
            transformOrigin: center.corner === "top-left" ? Item.TopLeft : center.corner === "top-right" ? Item.TopRight : center.corner === "bottom-left" ? Item.BottomLeft : Item.BottomRight
            clip: true
            radius: center.theme.radius ?? 12
            color: center.theme.card ?? "#1d1f27"
            border.width: 1
            border.color: center.theme.border ?? "#2c2f3a"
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
                        textFormat: Text.PlainText
                        text: center.unread > 0 ? center.unread + " unread" : (center.shell.history.length > 0 ? "All read" : "")
                        visible: text !== ""
                        color: center.theme.subtext ?? "#b9bccb"
                        font.family: center.theme.fontFamily ?? ""
                        font.pixelSize: Math.max(6, (center.theme.fontSize ?? 12) - 1)
                    }
                }
                CenterButton { id: markBtn; activeFocusOnTab: true; anchors.verticalCenter: parent.verticalCenter; theme: center.theme; hoverMs: center.shell.motion.fast; text: "Mark all read"; enabled: center.unread > 0; onClicked: center.shell.api.markRead(null) }
                CenterButton { id: clearBtn; activeFocusOnTab: true; anchors.verticalCenter: parent.verticalCenter; theme: center.theme; hoverMs: center.shell.motion.fast; text: "Clear all"; enabled: center.shell.history.length > 0; onClicked: center.shell.api.clearHistory() }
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
                T.ScrollBar.vertical: CenterScrollBar {
                    id: bar
                    theme: center.theme
                    thick: center.shell.tokens.scrollSize
                    hides: center.shell.tokens.scrollHide
                }
                // by key, so a change of the history moves the rows it is about and leaves the others, the scroll position and the selection alone
                model: ScriptModel { values: center.rows.map(r => r.key) }
                add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: center.motion.slow; easing.type: Easing.OutCubic } }
                remove: Transition { NumberAnimation { property: "opacity"; to: 0; duration: center.motion.fast } }
                displaced: Transition {
                    NumberAnimation { property: "y"; duration: center.motion.slow; easing.type: Easing.OutCubic }
                    NumberAnimation { property: "opacity"; to: 1; duration: center.motion.fast }
                }
                currentIndex: -1
                highlightFollowsCurrentItem: false
                delegate: Loader {
                    id: line
                    required property string modelData       // the row's key
                    required property int index
                    property var row: center.byKey[modelData]       // (kept while a row that is gone fades out)
                    Connections { target: center; function onByKeyChanged() { const r = center.byKey[line.modelData]; if (r) line.row = r } }
                    Component.onCompleted: line.row = center.byKey[modelData]
                    readonly property bool current: ListView.isCurrentItem && panel.activeFocus
                    width: ListView.view.width - bar.room
                    sourceComponent: line.row.kind === "group" ? groupHead : line.row.kind === "app" ? appHead : itemCard
                    Component {
                        id: appHead
                        CenterAppHead {
                            row: line.row; theme: center.theme; hoverMs: center.shell.motion.fast; current: line.current
                            onCollapse: center.toggleStack(line.row.stackKey)
                            onClear: center.clearStack(line.row.entries)
                        }
                    }
                    Component {
                        id: groupHead
                        Item {
                            implicitHeight: 26
                            HoverHandler { id: gh }
                            // uq-nav: Enter or Space on the selected heading folds it (CenterNav.qml)
                            TapHandler { onTapped: center.toggleFold(line.row.zone) }
                            Row {
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 7
                                Rectangle { width: 10; height: 10; radius: 5; color: center.accent(line.row.zone); anchors.verticalCenter: parent.verticalCenter }
                                Text {
                                    text: center.label(line.row.zone) + "  " + line.row.count + (line.row.unread > 0 ? "  (" + line.row.unread + " unread)" : "")
                                    textFormat: Text.PlainText      // app-supplied text: never rich text (it could load remote images)
                                    color: gh.hovered || line.current ? (center.theme.text ?? "#f2f3f7") : (center.theme.subtext ?? "#b9bccb")
                                    font.family: center.theme.fontFamily ?? ""
                                    font.pixelSize: center.theme.fontSize ?? 12
                                    font.weight: Font.DemiBold
                                }
                                PillGlyph {
                                    kind: "down"
                                    color: gh.hovered || line.current ? (center.theme.text ?? "#f2f3f7") : (center.theme.subtext ?? "#b9bccb")
                                    anchors.verticalCenter: parent.verticalCenter
                                    rotation: center.folded[line.row.zone] ? -90 : 0
                                    Behavior on rotation { NumberAnimation { duration: center.motion.base; easing.type: Easing.OutCubic } }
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
                            entry: line.row.entry; hoverMs: center.shell.motion.fast
                            accent: center.accent(line.row.zone)
                            theme: center.theme
                            now: center.now
                            stackCount: line.row.stackCount
                            stackUnread: line.row.unread ?? 0
                            inStack: line.row.inStack === true
                            live: { center.shell.kept.rev; return center.shell.kept.live(line.row.entry) }
                            hideText: center.shell.sharing
                            current: line.current
                            canOpenApp: live !== null && center.shell.focusApp.hasApp(live)
                            onOpened: line.row.stackCount > 1 ? center.toggleStack(line.row.stackKey) : center.open_(line.row.entry)
                            onViewed: center.view(line.row.entry.id)
                            onInvoked: key => center.press(line.row.entry.id, key)
                            onRemoved: line.row.stackCount > 1 ? center.clearStack(line.row.entries) : center.shell.api.removeHistory(line.row.entry.id, line.row.entry.t)
                          }
                        }
                    }
                }
            }
        }
    }
}
