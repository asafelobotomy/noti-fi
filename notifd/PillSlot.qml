import QtQuick

// What a popup's place on screen needs to know about its height, and, when the popup can be a pill (see Pill.qml), whether its full
// card is open and how far the pill has turned into it (`morph`). The height glides from one to the other, and to a card's new
// height when its Options list, graph or picture opens; the popup is drawn exactly this tall, so its frame grows with it.
//  - "hover" (the default): the card opens once the pointer has rested on the pill for a moment, so a pointer that only crosses a
//    pill opens nothing, and closes shortly after the pointer leaves, unless the card is in use (`busy`: pinned, a reply being
//    typed, a player or graph open, the width being dragged).
//  - "click": a click on the pill opens the card; the card's "Show less" button closes it.
Item {
    id: st
    property bool slim: false            // this popup is a pill
    property bool live: false            // on screen and settled: a change of height is shown as a movement
    property bool byClick: false         // pillExpand "click"
    property bool hovered: false         // the pointer is on the pill or its card
    property bool busy: false
    property real pillHeight: 0
    property real cardHeight: 0
    property int base: 140               // ms (see Motion.qml)
    property bool frozen: false          // on its way out: it keeps the height it has

    property bool open: false
    property bool forced: false          // an opened stack shows its pills' full cards ("Open all")
    readonly property bool shownOpen: open || forced
    readonly property bool compact: slim && !shownOpen
    readonly property real wanted: compact ? pillHeight : cardHeight
    readonly property real morph: turn.value          // 0 = the pill, 1 = the full card

    height: tall.value
    Ease { id: tall }
    Ease { id: turn }
    function follow() {
        if (frozen) return
        if (live) tall.glide(wanted, base); else tall.snap(wanted)
    }
    function from(h) { tall.snap(h); live = true; follow() }      // take over from a popup that was `h` tall
    onWantedChanged: follow()
    onCompactChanged: { if (live) turn.glide(compact ? 0 : 1, base); else turn.snap(compact ? 0 : 1) }
    Component.onCompleted: { turn.snap(compact ? 0 : 1); follow() }

    onSlimChanged: if (!slim) open = false
    onByClickChanged: open = false
    onHoveredChanged: {
        if (byClick || !slim) return
        if (hovered) { closeAfter.stop(); if (!open) openAfter.restart() }
        else { openAfter.stop(); if (open) closeAfter.restart() }
    }
    onBusyChanged: if (!busy && !hovered && open && !byClick) closeAfter.restart()
    Timer { id: openAfter; interval: 120; onTriggered: if (st.hovered) st.open = true }
    Timer { id: closeAfter; interval: 300; onTriggered: if (!st.hovered && !st.busy) st.open = false }
}
