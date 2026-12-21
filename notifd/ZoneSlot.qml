pragma ComponentBehavior: Bound
import QtQuick
import Quickshell

// One notification's place in its zone's column (see ZoneWindows.qml): its popup (a card, or a pill that opens into one), the
// heading of its group, the header of its opened stack and the edges of the pile behind it.
//
// How it moves. The column is laid out from the height of each place, and only those heights move, so the popups around one that
// arrives, leaves, opens or grows always move with it, in the same frame:
//  - `room` (0 to 1) is how much of its height the place takes. It opens as a popup arrives and closes as it leaves.
//  - `seen` (0 to 1) is how far the popup itself has come in: it fades, and slides from the screen edge its zone is on.
//  - in a collapsed stack only the front popup has a place. A new one takes the place over from the one in front (`takeOver`)
//    and slides in on top of it; when the front one leaves, the next is already there underneath.
// Whether a change is shown as a movement is decided where it happens (Ease.qml), never by a Behavior.
Item {
    id: slot
    required property int nid
    required property string zone
    required property int timeout
    required property bool leaving
    required property int gen
    required property bool pinned
    required property int userWidth
    required property int cardWidth
    required property real bgOpacity
    required property bool clickThrough
    required property bool noFocus
    required property string fontFamily
    required property real fontSize
    required property string timerStyle
    required property string popupStyle
    required property string group
    required property string priority
    required property bool media
    required property bool players
    required property string stackKey
    required property var daemon         // shell.qml: configuration, rows, stacks
    required property var win            // the zone's window
    required property var column         // the column this place is in
    readonly property var layout: daemon.layout
    readonly property var motion: daemon.motion

    readonly property bool mine: zone === win.modelData
    readonly property int rank: { daemon.topo; return layout.rankOf(nid, zone) }
    // a stack of notifications takes one place; expanded, it shows one list's worth (the rest scroll with the mouse wheel)
    readonly property var sinfo: { daemon.topo; return layout.stackInfo(nid) }
    readonly property bool stacked: stackKey !== "" && sinfo.count > 1
    readonly property bool expanded: stacked && sinfo.expanded
    // newest N places per zone are shown; older ones wait their turn
    readonly property bool shown: mine && !leaving && rank < layout.cap() && (!stacked
        || (expanded ? (sinfo.idx >= sinfo.offset && sinfo.idx < sinfo.offset + sinfo.listMax) : sinfo.idx === 0))
    readonly property bool head: { daemon.topo; return mine && layout.isGroupHead(nid, zone, group) }
    readonly property bool stackFirst: { daemon.topo; return mine && layout.ownsHeader(nid) }     // the opened stack's header is on this place
    readonly property bool piled: stacked && !expanded && shown
    readonly property real pileH: piled && (win.pileDir === "down" || win.pileDir === "up") ? 5 * Math.min(3, sinfo.count - 1) + 2 : 0
    readonly property alias popupItem: popup
    // A pill (popupStyle "pill") is the popup drawn as one slim line; `open` shows its full card instead. See PillSlot.qml.
    readonly property bool slim: popupStyle === "pill"
    readonly property real bodyH: body.height
    // the height it has once everything has settled: the window makes room for this at once (ZoneWindows.qml)
    readonly property real finalH: (stackFirst ? 26 : 0) + (shown ? (head ? 20 : 0) + body.wanted + pileH + daemon.cfg.spacing : 0)

    property bool ready: false
    property bool onStage: false         // drawn: from the moment it arrives until it has faded out
    property bool fresh: false           // on its way in
    property bool slides: true           // it comes and goes by the screen edge (popups of a stack being opened or closed don't)
    property var cover: null             // the popup that took this one's place in a collapsed stack and is sliding in over it
    Ease { id: room }
    Ease { id: seen; onDone: slot.settled() }
    Ease { id: headRoom }
    Ease { id: headerRoom }
    Ease { id: pileRoom }
    readonly property alias seenNow: seen.value
    readonly property alias pileNow: pileRoom.value
    readonly property alias headerNow: headerRoom.value
    PillSlot {
        id: body
        slim: slot.slim; frozen: !slot.shown; forced: slot.sinfo.full === true
        byClick: slot.daemon.cfg.theme.pillExpand === "click"
        base: slot.motion.base
        hovered: slot.pointerOn; busy: popup.busy || popup.pinned
        pillHeight: pillLoader.item ? pillLoader.item.implicitHeight : 0; cardHeight: popup.implicitHeight
    }

    function enter() {
        onStage = true
        cover = null
        slides = layout.toggling === ""
        const was = layout.toggling === "" && !expanded ? win.frontOf(slot) : null
        if (was !== null) {                            // this stack's place has been here all along
            body.from(was.bodyH)
            pileRoom.snap(was.pileNow); pileRoom.glide(pileH, motion.base)
            headRoom.snap(head ? 20 : 0)
            room.snap(1)
            if (was.leaving) { seen.snap(1); was.standIn(null) }
            else { seen.snap(0); fresh = true; seen.glide(1, motion.slow); was.standIn(slot) }
            return
        }
        if (!room.running && room.value === 0) { body.live = false; body.follow(); pileRoom.snap(pileH); headRoom.snap(head ? 20 : 0) }
        fresh = true
        room.glide(1, motion.slow)
        if (layout.toggling !== "" && !expanded) seen.snap(1)      // the front of a closing stack, scrolled away until now: the others go under it
        else seen.glide(1, motion.slow)
        if (seen.value === 1) settled()                // it was still there, covered by the front of its stack
    }
    // another popup has this one's place now: `by` slides in on top of it (it stays underneath until covered), or, with null, it
    // was the front of its stack and fades out over the next one
    function standIn(by) { room.snap(0); cover = by }
    function exit() {
        fresh = false
        if (cover !== null || !onStage) return
        slides = layout.toggling === "" && !(expanded && !leaving)
        room.glide(0, motion.slow)
        // a stack being closed: its popups go back under the front one, solid until they are there
        if (layout.toggling !== "") seen.glide(0, motion.slow, Easing.InExpo)
        else seen.glide(0, motion.fast * 1.2, Easing.OutQuad)
    }
    function settled() {
        if (seen.value === 1) { fresh = false; body.live = true; win.covered(slot) }
        else if (!shown) { onStage = false; body.live = false }
    }
    function uncover() { cover = null; seen.snap(0); settled() }       // fully hidden by the popup in front

    onLeavingChanged: if (leaving && cover !== null) seen.glide(0, motion.fast)       // the whole stack goes: it fades with the front
    onShownChanged: if (ready) { if (shown) enter(); else exit() }
    onPileHChanged: if (ready && shown && onStage) pileRoom.glide(pileH, motion.base)
    onHeadChanged: if (ready && shown && onStage) headRoom.glide(head ? 20 : 0, motion.base)
    // the header moves only when the stack opens or closes; passing from one place to the next, it stays where it is
    onStackFirstChanged: if (ready) {
        if (layout.toggling !== "" || !layout.stackInfo(nid).expanded) headerRoom.glide(stackFirst ? 26 : 0, motion.slow)
        else headerRoom.snap(stackFirst ? 26 : 0)
    }
    Component.onCompleted: { ready = true; headerRoom.snap(stackFirst ? 26 : 0); if (shown) enter() }

    readonly property real innerH: headRoom.value + body.height + pileRoom.value + daemon.cfg.spacing
    width: column.width
    height: Math.max(onStage ? 0.01 : 0, headerRoom.value + innerH * room.value)      // (a Column does not draw an item with no height at all)
    visible: onStage || headerRoom.value > 0
    z: cover !== null ? -2 : leaving && room.value === 0 ? 1 : fresh || !shown ? -1 - 0.01 * sinfo.idx : 0
    // a zone at the bottom grows upwards: what is in the place stays on its lower edge, so an arriving popup is where it belongs at once
    readonly property real lift: win.atBottom && cover === null && !(leaving && room.value === 0) ? innerH * (room.value - 1) : 0
    readonly property real away: slides && motion.slides ? 24 * (1 - seen.value) : 0
    // where the popup rests; `away` is how far it still is from there
    readonly property real restX: win.atRight ? column.width - win.padR - popup.width
        : win.atCenter ? win.padL + (column.width - win.padL - win.padR - popup.width) / 2 : win.padL
    readonly property real restY: (cover !== null ? cover.y - y : 0) + lift + headerRoom.value + headRoom.value
        + (win.pileDir === "up" ? pileRoom.value : 0)      // a pile pointing up sits above
    // over or under a popup of its own stack it is solid almost at once, so two texts are never read through each other
    readonly property real fade: motion.still ? (onStage ? 1 : 0) : Math.min(1, seen.value * (fresh && (!slides || !room.running) ? 3 : 1.2))

    // the heading of a group of notifications (same app/site, same kind) that are kept together
    Text {
        visible: slot.onStage && headRoom.value > 0
        opacity: slot.fade * headRoom.value / 20
        x: popup.x + 4
        y: popup.y - 18
        width: Math.max(0, popup.width - 8)
        text: slot.group
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: slot.win.zone.accent ?? slot.daemon.cfg.theme.subtext
        font.pixelSize: 11
        font.weight: Font.DemiBold
        font.family: slot.fontFamily
    }

    // the edges of the cards behind a collapsed stack, and the header of an opened one (see StackPile.qml)
    StackPile { place: slot; front: popup; daemon: slot.daemon; zoneWin: slot.win }
    // the mouse wheel over an expanded stack scrolls through its notifications
    WheelHandler {
        enabled: slot.expanded
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => slot.layout.scrollStack(slot.zone, slot.stackKey, event.angleDelta.y > 0 ? -1 : 1)
    }

    // the pointer is "on this popup" when it is over the pill or the card, whichever is showing
    HoverHandler { id: slotHover; enabled: slot.slim }
    readonly property bool pointerOn: {
        const p = slotHover.point.position
        return slotHover.hovered && p.x >= popup.x && p.x <= popup.x + popup.width && p.y >= popup.y && p.y <= popup.y + bodyH
    }
    // a pill turns into its card in one frame: the frame grows, the pill's line fades out of it, then the card's contents fade in
    Loader {
        id: pillLoader
        active: slot.slim
        x: popup.x; y: popup.y; z: 1; width: popup.width; height: slot.bodyH
        visible: slot.onStage && body.morph < 0.4
        opacity: slot.fade
        enabled: body.compact
        sourceComponent: Pill {
            card: popup
            bare: body.morph > 0
            wordsOpacity: Math.max(0, 1 - body.morph / 0.4)
            expandOnClick: body.byClick
            onExpand: body.open = true
        }
    }

    Popup {
        id: popup
        visible: slot.onStage && (!slot.slim || body.morph > 0)
        opacity: slot.fade
        contentOpacity: slot.slim ? Math.max(0, (body.morph - 0.4) / 0.6) : 1
        height: slot.bodyH
        held: slot.slim && slot.pointerOn
        collapsible: slot.slim && body.byClick && !body.forced
        onCollapse: body.open = false
        width: slot.userWidth > 0 ? slot.userWidth : slot.cardWidth
        x: slot.restX + slot.win.slideX * slot.away
        y: slot.restY + slot.win.slideY * slot.away
        notif: { slot.daemon.rev; return slot.daemon.byId[slot.nid] ?? null }
        theme: slot.daemon.cfg.theme
        accent: slot.win.zone.accent
        label: slot.win.zone.label
        timeoutMs: slot.timeout
        gen: slot.gen
        active: slot.shown
        pinned: slot.pinned
        bgOpacity: slot.bgOpacity
        fontFamily: slot.fontFamily
        fontSize: slot.fontSize
        timerStyle: slot.timerStyle
        noFocus: slot.noFocus
        clickThrough: slot.clickThrough
        handleOnLeft: slot.win.atRight
        centered: slot.win.atCenter
        maxWidth: slot.win.screenW - 2 * slot.daemon.cfg.margin
        priority: slot.priority
        media: slot.media
        players: slot.players
        samples: { slot.daemon.transfers.rev; return slot.daemon.transfers.samplesFor(slot.nid) }
        chartDefault: slot.daemon.cfg.transfer.chart
        graphOpen: slot.daemon.cfg.transfer.open === true
        hideText: slot.daemon.sharing
        moveMs: slot.motion.slow; hoverMs: slot.motion.fast
        stackCount: slot.stacked && slot.sinfo.idx === 0 ? slot.sinfo.count : 1
        stackExpanded: slot.expanded
        onStackToggled: slot.layout.toggleStack(slot.zone, slot.stackKey)
        onStackClosed: slot.layout.dismissStack(slot.zone, slot.stackKey)
        onDismissed: { const n = slot.daemon.byId[slot.nid]; if (n && !slot.leaving) n.dismiss() }
        onActionRan: slot.daemon.focusApp.raise(slot.daemon.byId[slot.nid])
        hasIcon: name => Quickshell.iconPath(name, true) !== ""
        canOpenApp: { slot.daemon.topo; return slot.daemon.focusApp.hasApp(slot.daemon.byId[slot.nid]) }
        onViewed: slot.daemon.focusApp.view(slot.daemon.byId[slot.nid])
        onExpired: { if (!slot.leaving) slot.daemon.timedOut(slot.nid) }
        onPinToggled: slot.layout.setPinned(slot.nid, !slot.pinned)
        onResized: w => slot.layout.setUserWidth(slot.nid, w)
    }
    // a closed notification keeps its text and picture until its popup has faded out (Quickshell would drop it at once)
    RetainableLock { object: slot.nid > 0 ? popup.notif : null; locked: slot.nid > 0 && popup.notif !== null }
}
