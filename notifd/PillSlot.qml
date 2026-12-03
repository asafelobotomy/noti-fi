import QtQuick

// What a popup's place on screen needs to know when the popup can be a pill (see Pill.qml): whether its full card is open, how
// tall the place is while one turns into the other, and uQ's motion for it (a popup's way in: 140 ms, starting quick and settling,
// from 96% of its size; hover feedback and the way out: 100 ms).
//  - "hover" (the default): the card opens once the pointer has rested on the pill for a moment, so a pointer that only crosses a
//    pill opens nothing, and closes shortly after the pointer leaves, unless the card is in use (`busy`: pinned, a reply being
//    typed, a player or graph open, the width being dragged).
//  - "click": a click on the pill opens the card; the card's "Show less" button closes it.
Item {
    id: st
    property bool slim: false            // this popup is a pill
    property bool live: false            // on screen and not on its way out
    property bool byClick: false         // pillExpand "click"
    property bool hovered: false         // the pointer is on the pill or its card
    property bool busy: false
    property real pillHeight: 0
    property real cardHeight: 0

    property bool open: false
    property bool forced: false          // an opened stack shows its pills' full cards ("Open all")
    readonly property bool shownOpen: open || forced
    readonly property int fast: 100
    readonly property int base: 140
    readonly property real popScale: 0.96
    readonly property real wanted: slim && !shownOpen ? pillHeight : cardHeight
    readonly property bool moving: height !== wanted     // on its way from one height to the other

    height: wanted
    Behavior on height { enabled: st.slim && st.live; NumberAnimation { duration: st.base; easing.type: Easing.OutCubic } }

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
