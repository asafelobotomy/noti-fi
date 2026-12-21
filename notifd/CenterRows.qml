import QtQml

// What the notification list shows, kept apart from its window so it can be tested on its own (tests/qml/tst_centerrows.qml).
// A heading per group (zone), in the config's order and then any group no longer configured. Under it, each app's notifications
// form a stack, as in macOS's Notification Center: an app with one notification shows it; an app with more shows its newest with
// the others peeking out behind it ("item" with stackCount > 1). Opening a stack lists all of them under an "app" heading with
// Show less and Clear. A folded group shows only its heading. Rows keep the history's order (newest first), by each app's newest.
// `key` says which row is which from one build to the next: the list animates what came, went or moved, and keeps the rest.
QtObject {
    // the key of an app's stack in a group: the app's name as the history has it
    function stackKey(zone, app) { return zone + "\u0001" + (app || "") }

    // history: newest first; zones: the config's zones; folded: zone -> true; openStacks: stackKey -> true
    function build(history, zones, folded, openStacks) {
        const by = {}
        for (const h of history) (by[h.zone] = by[h.zone] || []).push(h)
        const order = Object.keys(zones).filter(z => by[z]).concat(Object.keys(by).filter(z => !(z in zones)))
        const out = []
        for (const z of order) {
            const list = by[z]
            out.push({ key: "group|" + z, kind: "group", zone: z, count: list.length, unread: list.filter(h => h.read !== true).length })
            if (folded[z]) continue
            const apps = [], of = {}
            for (const h of list) {
                const k = stackKey(z, h.app)
                if (!of[k]) { of[k] = []; apps.push(k) }
                of[k].push(h)
            }
            for (const k of apps) {
                const mine = of[k]
                if (mine.length === 1) out.push({ key: "item|" + k, kind: "item", zone: z, entry: mine[0], stackCount: 1, stackKey: k })
                else if (openStacks[k]) {
                    out.push({ key: "app|" + k, kind: "app", zone: z, app: mine[0].app, count: mine.length, stackKey: k, entries: mine })
                    mine.forEach((h, i) => out.push({ key: "one|" + h.id + "|" + h.t + "|" + (h.id === undefined ? i : ""), kind: "item", zone: z, entry: h, stackCount: 1, stackKey: k, inStack: true }))
                } else
                    out.push({ key: "item|" + k, kind: "item", zone: z, entry: mine[0], stackCount: mine.length, stackKey: k,
                               unread: mine.filter(h => h.read !== true).length, entries: mine })
            }
        }
        return out
    }
}
