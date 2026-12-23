pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland

// One layer-shell window per zone, showing that zone's popups.
Variants {
    id: zones
    required property var root          // the daemon (shell.qml): configuration, rows, stacks
    model: Object.keys(root.cfg.zones)

    PanelWindow {
        id: win
        required property string modelData
        readonly property var zone: root.cfg.zones[modelData]
        readonly property bool free: zone.anchor === "free"
        readonly property real fx: free ? Math.min(1, Math.max(0, Number(zone.x))) : 0
        readonly property real fy: free ? Math.min(1, Math.max(0, Number(zone.y))) : 0
        // vertical: top / middle / bottom (a free zone grows down from the upper half and up from the lower half)
        readonly property bool atTop: free ? fy <= 0.5 : zone.anchor.startsWith("top")
        readonly property bool atBottom: free ? fy > 0.5 : zone.anchor.startsWith("bottom")
        // horizontal: left / center / right (a free zone is placed from its left edge)
        readonly property bool atLeft: free ? true : zone.anchor.endsWith("left")
        readonly property bool atCenter: !free && (zone.anchor.endsWith("center") || zone.anchor === "center")
        readonly property bool atRight: !free && !atLeft && !atCenter

        screen: root.screens.popups
        readonly property real screenW: screen ? screen.width : 1920
        readonly property real screenH: screen ? screen.height : 1080
        // the window is as wide as the widest popup it shows (popups can have their own width, or be resized by hand)
        readonly property real zw: { root.topo; return root.layout.zoneWidth(modelData) }
        readonly property real baseW: zone.width ?? root.cfg.width
        // which way a collapsed stack's pile points: away from the screen edge the zone is closest to (down from the top,
        // up from the bottom, inwards from the middle of a side). A free zone measures its distance to each edge.
        readonly property string pileDir: {
            if (!free) return atBottom ? "up" : atTop ? "down" : atLeft ? "right" : atRight ? "left" : "down"
            const l = fx * Math.max(0, screenW - baseW), d = [
                { dir: "down", gap: fy * screenH }, { dir: "up", gap: (1 - fy) * screenH },
                { dir: "right", gap: l }, { dir: "left", gap: Math.max(0, screenW - baseW - l) }]
            return d.reduce((a, b) => b.gap < a.gap ? b : a).dir
        }
        readonly property real pileRoom: 17     // how far the pile reaches past its card: 5 px for each of up to three cards, and 2
        readonly property real padL: pileDir === "left" ? pileRoom : 0
        readonly property real padR: pileDir === "right" ? pileRoom : 0

        // which way a popup comes in: from the screen edge its zone is on (a free zone's: the one it is closest to); a zone in
        // the very centre has no edge, and its popups only fade
        readonly property int slideX: free ? (pileDir === "right" ? -1 : pileDir === "left" ? 1 : 0) : atLeft ? -1 : atRight ? 1 : 0
        readonly property int slideY: free ? (pileDir === "down" ? -1 : pileDir === "up" ? 1 : 0) : !atCenter ? 0 : atTop ? -1 : atBottom ? 1 : 0
        // The room between the zone and its screen edges is part of the window (clicks there pass through: see `mask`), so a popup
        // sliding in is cut off by the edge of the screen and not by the window.
        readonly property real edge: root.cfg.margin
        readonly property real freeX: Math.max(0, Math.round(fx * Math.max(0, screenW - baseW)) - padL)
        readonly property real roomL: free ? Math.min(24, freeX) : atLeft ? edge : 0
        readonly property real roomR: free ? 24 : atRight ? edge : 0
        readonly property real roomT: free ? (atTop ? Math.min(24, Math.round(fy * screenH)) : 0) : atTop ? edge : 0
        readonly property real roomB: free ? (atBottom ? Math.min(24, Math.round((1 - fy) * screenH)) : 0) : atBottom ? edge : 0

        // While a zone has popups its window is as tall as the screen, and otherwise 1 px: a window that is resized as its popups
        // move cuts them off, stops for a few frames, or (held at the bottom or the right) shows its old picture in the wrong place
        // for one. Clicks beside the popups pass through (see `mask`). For the same reason one at the right or in the middle
        // widens in big steps.
        readonly property real needH: {
            let h = more.finalH
            for (let i = 0; i < rep.count; i++) { const s = rep.itemAt(i); if (s) h += s.finalH }
            return h
        }
        property real heldH: 0
        property real heldW: 1
        onNeedHChanged: Qt.callLater(hold)       // (once a change of the rows is complete, before the next frame)
        onZwChanged: Qt.callLater(hold)
        function hold() {
            heldH = Math.max(heldH, wantH)       // (it goes once the last popup has faded out: giveBack)
            if (zw > heldW) heldW = atLeft || heldW <= 1 ? zw : Math.max(zw, Math.min(screenW - roomL - roomR - padL - padR, Math.ceil(zw / 320) * 320))
            if (heldH > wantH || (heldW > zw && (atLeft || needH === 0))) giveBack.restart(); else giveBack.stop()
        }
        readonly property real wantH: needH === 0 ? 0 : Math.max(needH, screenH - roomT - roomB)
        Component.onCompleted: hold()
        Timer { id: giveBack; interval: root.motion.slow + 180; onTriggered: { win.heldH = win.wantH; if (win.atLeft || win.needH === 0) win.heldW = win.zw } }

        // the popup now in front of `s`'s collapsed stack, when `s` can take its place over: nothing else is between the two
        function frontOf(s) {
            let at = -1, front = -1
            for (let i = 0; i < rep.count; i++) {
                const o = rep.itemAt(i)
                if (o === s) at = i
                else if (o && o.onStage && o.cover === null && o.mine && o.stackKey === s.stackKey && s.stackKey !== "" && !o.stackFirst && o.seenNow > 0.3
                    && (front < 0 || !o.leaving)) front = i
            }
            if (front < 0) return null
            if (at < 0) at = 0                       // it is being created, and is not in the list yet
            for (let i = Math.min(at, front) + 1; i < Math.max(at, front); i++) {
                const o = rep.itemAt(i)
                if (o && o.onStage && o.stackKey !== s.stackKey) return null
            }
            return rep.itemAt(front)
        }
        // `s` has slid in: what it covers is done
        function covered(s) { for (let i = 0; i < rep.count; i++) { const o = rep.itemAt(i); if (o && o.cover === s) o.uncover() } }

        // an edge left unanchored means "centred on that axis"
        // (the very centre holds on to the top: a window with no edge at all ended up at the right of the screen. While it has
        // popups it is as tall as the screen, with them in its middle.)
        anchors { top: atTop || zone.anchor === "center"; bottom: atBottom; left: atLeft; right: atRight }
        margins {
            top: free && atTop ? Math.round(fy * screenH) - roomT : 0
            bottom: free && atBottom ? Math.round((1 - fy) * screenH) - roomB : 0
            left: free ? freeX - roomL : 0
        }
        implicitWidth: heldW + padL + padR + roomL + roomR
        implicitHeight: Math.max(1, 2 * Math.ceil((heldH + (heldH > 0 ? roomT + roomB : 0)) / 2))      // even, so a centred zone never sits on half a pixel
        exclusionMode: ExclusionMode.Normal   // respect panels (taskbar)
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "notifd-" + modelData
        // take keyboard focus only when you click into a reply box, never otherwise (and never for popups set to "no focus")
        readonly property bool wantsKeys: { root.topo; return root.layout.zoneWantsKeys(modelData) }
        WlrLayershell.keyboardFocus: wantsKeys ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        color: "transparent"

        // Where clicks land on this window: on the popups, except those set to "click through", which let clicks reach what is underneath.
        readonly property var ctRects: {
            root.topo; stack.height; win.zw
            const out = []
            for (let i = 0; i < rep.count; i++) {
                const sl = rep.itemAt(i)
                if (!sl || !sl.shown || !sl.clickThrough) continue
                out.push({ i: i, x: stack.x + sl.x + sl.restX, y: stack.y + sl.y + sl.restY, w: sl.popupItem.width, h: sl.bodyH })   // `i` keeps equal rectangles distinct (Variants drops duplicates)
            }
            return out
        }
        Variants {
            id: ctRegions
            model: win.ctRects
            Region {
                required property var modelData
                intersection: Intersection.Subtract
                x: modelData.x
                y: modelData.y
                width: modelData.w
                height: modelData.h
            }
        }
        // Always mapped (so delegates exist); input only where a popup is, nothing when empty.
        mask: Region { item: stack.height > 0 ? stack : null; regions: ctRegions.instances }

        Column {
            id: stack
            x: win.roomL
            width: parent.width - win.roomL - win.roomR
            // (positions worked out here, not anchors: the window's own height changes only before and after a movement)
            y: win.atBottom ? parent.height - win.roomB - height : win.atTop ? win.roomT : Math.round((parent.height - height) / 2)

            Repeater {
                id: rep
                model: zones.root.rowList
                delegate: ZoneSlot { daemon: zones.root; win: win; column: stack }
            }

            // "+N more" when a zone has more notifications than it shows
            Item {
                id: more
                readonly property int count: { root.topo; return root.layout.waiting(win.modelData) }
                readonly property real finalH: count > 0 ? 30 : 0
                property int last: 0             // what it says while it fades out
                onCountChanged: if (count > 0) last = count
                width: stack.width
                height: finalH
                Behavior on height { NumberAnimation { duration: root.motion.slow; easing.type: Easing.OutCubic } }
                opacity: height / 30
                visible: height > 0
                Rectangle {
                    anchors {
                        right: win.atRight ? parent.right : undefined
                        left: win.atLeft ? parent.left : undefined
                        leftMargin: win.padL
                        horizontalCenter: win.atCenter ? parent.horizontalCenter : undefined
                    }
                    width: moreText.implicitWidth + 24
                    height: 24
                    radius: Math.min(height / 2, root.cfg.theme.radius ?? 12)
                    color: root.cfg.theme.card
                    border.width: 1
                    border.color: root.cfg.theme.border
                    Text {
                        id: moreText
                        anchors.centerIn: parent
                        textFormat: Text.PlainText
                        text: "+" + more.last + " more waiting"
                        color: root.cfg.theme.subtext
                        font.pixelSize: 11
                    }
                }
            }
        }
    }
}
