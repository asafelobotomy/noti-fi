import QtQuick
import QtTest
import "../../notifd"

// The notification list's rows: groups, and each app's notifications as one stack that opens under an app heading.
TestCase {
    name: "CenterRows"
    CenterRows { id: rows }

    function h(id, app, zone, read) { return { id: id, t: 100 - id, app: app, zone: zone || "personal", read: read === true } }
    readonly property var zones: ({ personal: {}, system: {} })
    // newest first, as the history keeps them
    readonly property var history: [h(1, "Signal"), h(2, "Firefox"), h(3, "Signal", "personal", true), h(4, "Signal"), h(5, "Disks", "system")]

    function kinds(out) { return out.map(r => r.kind + (r.kind === "item" ? ":" + r.entry.id + "x" + r.stackCount : r.kind === "app" ? ":" + r.app : ":" + r.zone)).join(" ") }

    function test_each_app_is_one_stack_led_by_its_newest() {
        const out = rows.build(history, zones, {}, {})
        compare(kinds(out), "group:personal item:1x3 item:2x1 group:system item:5x1")
        compare(out[1].unread, 2, "the stack counts its unread")
        compare(out[1].entries.length, 3)
    }
    function test_an_opened_stack_lists_all_under_its_heading() {
        const out = rows.build(history, zones, {}, { [rows.stackKey("personal", "Signal")]: true })
        compare(kinds(out), "group:personal app:Signal item:1x1 item:3x1 item:4x1 item:2x1 group:system item:5x1")
        verify(out[2].inStack)
        compare(out[1].count, 3)
    }
    function test_each_row_has_its_own_key_and_keeps_it() {
        const open = { [rows.stackKey("personal", "Signal")]: true }
        const keys = rows.build(history, zones, {}, open).map(r => r.key)
        compare(new Set(keys).size, keys.length, keys.join(" "))
        const more = rows.build([h(0, "News")].concat(history), zones, {}, open).map(r => r.key)
        compare(more.filter(k => keys.indexOf(k) >= 0).join(), keys.join(), "a new notification only adds its own row")
    }
    function test_a_folded_group_shows_only_its_heading() {
        const out = rows.build(history, zones, { personal: true }, {})
        compare(kinds(out), "group:personal group:system item:5x1")
        compare(out[0].count, 4)
    }
    function test_same_app_in_two_groups_is_two_stacks() {
        const out = rows.build([h(1, "Signal"), h(2, "Signal", "system"), h(3, "Signal")], zones, {}, {})
        compare(kinds(out), "group:personal item:1x2 group:system item:2x1")
    }
    function test_keys_on_stacks() {
        const nav = Qt.createQmlObject('import "../../notifd"; CenterNav {}', this)
        compare(nav.action({ kind: "item", stackCount: 3, entry: {} }, Qt.Key_Return).what, "stack", "Enter opens a closed stack")
        compare(nav.action({ kind: "app" }, Qt.Key_Space).what, "stack", "Enter on an app heading closes its stack")
        compare(nav.action({ kind: "app" }, Qt.Key_Delete).what, "clear", "Delete on an app heading clears it, like its Clear button")
        compare(nav.action({ kind: "item", stackCount: 1, entry: {} }, Qt.Key_Return).what, "open")
    }
}
