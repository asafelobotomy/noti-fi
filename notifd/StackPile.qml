import QtQuick

// What a stack draws around its popups (see ZoneWindows.qml): collapsed, the edges of the cards behind the front one, so it reads
// as a pile; opened, a header over its list with how many there are, which ones are in view, and its buttons: Open all / Pills
// (a stack of pills shows their full cards, or the pills again; theme.stackOpenPills is where it starts), Collapse and Clear all.
// Clear all, like the pile's X, leaves the notifications unread.
Item {
    id: pile
    required property var place          // the popup's place in the zone
    required property var front          // the popup in front
    required property var daemon          // the daemon
    required property var zoneWin        // the zone's window: accent
    readonly property var theme: daemon.cfg.theme
    readonly property real r: Math.max(0, (theme.radius ?? 12) - 2)
    readonly property color accent: zoneWin.zone.accent ?? theme.text
    anchors.fill: parent

    // the cards behind: as many as wait behind the front one, at most three, each a little smaller and fainter. The pile points
    // away from the screen edge the zone is closest to (zoneWin.pileDir: down, up, left or right); each card peeks out 5 px further.
    readonly property string dir: zoneWin.pileDir
    readonly property bool across: dir === "left" || dir === "right"
    Repeater {
        model: pile.place.stacked && !pile.place.expanded && pile.place.shown ? Math.min(3, pile.place.sinfo.count - 1) : 0
        delegate: Rectangle {
            required property int index
            readonly property real inset: 8 * (index + 1)
            readonly property real reach: 5 * (index + 1)
            readonly property real bodyH: pile.place.bodyH
            x: pile.dir === "right" ? pile.front.x + pile.front.width - 12 + reach
                : pile.dir === "left" ? pile.front.x - 2 - reach : pile.front.x + inset
            y: pile.dir === "down" ? pile.front.y + bodyH - 12 + reach
                : pile.dir === "up" ? pile.front.y - 2 - reach : pile.front.y + inset
            width: pile.across ? 14 : pile.front.width - 2 * inset
            height: pile.across ? Math.max(14, bodyH - 2 * inset) : 14
            radius: Math.min(height / 2, pile.r)
            color: pile.theme.button
            opacity: 0.95 - 0.2 * index
            border.width: 1
            border.color: pile.theme.border
            z: -1 - index
        }
    }

    Rectangle {
        visible: pile.place.stackFirst
        x: pile.front.x
        y: pile.place.headH
        width: pile.front.width
        height: 22
        radius: Math.min(height / 2, pile.r)
        color: pile.theme.button
        border.width: 1
        border.color: pile.theme.border
        Text {
            anchors { left: parent.left; leftMargin: 8; right: buttons.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
            readonly property var s: pile.place.sinfo
            text: s.count > s.listMax ? (s.offset + 1) + "–" + Math.min(s.count, s.offset + s.listMax) + " of " + s.count + ", scroll for more" : s.count + " notifications"
            elide: Text.ElideRight
            color: pile.theme.subtext
            font.pixelSize: 11
            font.family: pile.place.fontFamily
        }
        Row {
            id: buttons
            anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
            spacing: 12
            Repeater {
                model: [
                    { id: "full", text: pile.place.sinfo.full ? "Pills" : "Open all", on: pile.place.slim },
                    { id: "collapse", text: "Collapse", on: true },
                    { id: "clear", text: "Clear all", on: true }
                ]
                delegate: Text {
                    required property var modelData
                    visible: modelData.on
                    text: modelData.text
                    color: tap.pressed ? Qt.darker(pile.accent, 1.3) : pile.accent
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    font.family: pile.place.fontFamily
                    Accessible.role: Accessible.Button
                    Accessible.name: text
// uq-nav: popups never take the keyboard; the notification centre has every notification: Enter opens or closes an app's stack, Delete on its heading clears it
                    TapHandler {
                        id: tap
                        onTapped: {
                            const L = pile.daemon.layout, z = pile.place.zone, k = pile.place.stackKey
                            if (modelData.id === "full") L.toggleFull(z, k)
                            else if (modelData.id === "collapse") L.toggleStack(z, k)
                            else L.dismissStack(z, k)
                        }
                    }
                }
            }
        }
    }
}
