import QtQuick
import QtTest
import "../../notifd"

// A notification's buttons: "View" first (the way to its source), then the app's own; in the popup and in the notification list.
Item {
    id: host
    width: 600; height: 400

    property int dismissed: 0
    property int viewed: 0
    property int actionRan: 0
    property int opened: 0
    property var invoked: []

    function notif(actions, more) {
        return Object.assign({ appName: "app", summary: "Hello", body: "text", hints: {}, image: "", appIcon: "", desktopEntry: "", resident: false, actions: actions }, more || {})
    }
    // the button labelled `text`, anywhere under `root` (a popup's is the box around its label; the list's has the label itself)
    function button(root, text) {
        for (let i = 0; i < root.children.length; i++) {
            const c = root.children[i]
            if (c.text === text) return c instanceof Text ? c.parent : c
            const f = button(c, text)
            if (f) return f
        }
        return null
    }

    NotifButtons { id: buttons }

    Component {
        id: cardComp
        Popup {
            x: 20; y: 20; width: 400; height: 160
            timeoutMs: 0
            notif: host.notif([])
            onDismissed: host.dismissed++
            onViewed: host.viewed++
            onActionRan: host.actionRan++
        }
    }
    Component {
        id: rowComp
        CenterItem {
            x: 20; y: 200; width: 400
            entry: ({ id: 7, t: 1, app: "app", summary: "Hello", body: "text", zone: "personal", read: false })
            accent: "#60a5fa"; theme: ({}); now: 2
            onOpened: host.opened++
            onViewed: host.viewed++
            onInvoked: key => { host.invoked = host.invoked.concat([key]) }
        }
    }

    TestCase {
        name: "NotifButtons"
        when: windowShown

        function init() { host.dismissed = 0; host.viewed = 0; host.actionRan = 0; host.opened = 0; host.invoked = [] }
        function labels(list) { return list.map(b => b.text) }
        function press(root, item) {
            const p = root.mapFromItem(item, item.width / 2, item.height / 2)
            mouseMove(root, p.x, p.y)       // hover first, as a pointer would
            mouseClick(root, p.x, p.y)
        }

        function test_view_comes_first_when_the_app_sent_a_default_action() {
            const l = buttons.list(host.notif([{ identifier: "0", text: "Reply" }, { identifier: "default", text: "Activate" }, { identifier: "settings", text: "Settings" }]), false)
            compare(labels(l), ["View", "Reply", "Settings"], "Chromium's Activate is never a button of its own")
            verify(l[0].view === true)
        }
        function test_view_needs_somewhere_to_go() {
            compare(labels(buttons.list(host.notif([]), false)), [], "a script's notification with no app behind it has nothing to view")
            compare(labels(buttons.list(host.notif([]), true)), ["View"], "no default action, but the daemon knows the app")
            compare(labels(buttons.list(host.notif([{ identifier: "mute", text: "Mute" }]), true)), ["View", "Mute"])
            compare(labels(buttons.list(null, true)), ["View"])
        }
        function test_an_apps_own_view_button_stands_in() {
            const l = buttons.list(host.notif([{ identifier: "default", text: "Open" }, { identifier: "view", text: " view " }]), true)
            compare(l.length, 1)
            compare(l[0].identifier, "view")
        }
        function test_blank_and_repeated_labels_are_left_out() {
            const l = buttons.list(host.notif([{ identifier: "a", text: "" }, { identifier: "b", text: "  " }, { identifier: "c", text: "Open" }, { identifier: "d", text: "open" }, { identifier: "e" }]), false)
            compare(l.length, 1)
            compare(l[0].identifier, "c")
        }

        function test_popup_view_goes_to_the_source_and_closes_the_popup() {
            const card = createTemporaryObject(cardComp, host, { notif: host.notif([{ identifier: "default", text: "Activate" }]) })
            wait(300)
            verify(host.button(card, "Activate") === null)
            press(card, host.button(card, "View"))
            compare(host.viewed, 1)
            compare(host.dismissed, 1)
            compare(host.actionRan, 0, "View is the daemon's, not one of the app's buttons")
        }
        function test_popup_shows_view_for_a_known_app_and_none_for_a_script() {
            const card = createTemporaryObject(cardComp, host)
            wait(300)
            verify(host.button(card, "View") === null)
            card.canOpenApp = true
            wait(50)
            verify(host.button(card, "View") !== null)
        }
        function test_popup_view_keeps_a_resident_notification() {
            const card = createTemporaryObject(cardComp, host, { canOpenApp: true, notif: host.notif([], { resident: true }) })
            wait(300)
            press(card, host.button(card, "View"))
            compare(host.viewed, 1)
            compare(host.dismissed, 0)
        }
        function test_popup_app_button_runs_its_action() {
            let ran = 0
            const card = createTemporaryObject(cardComp, host, { notif: host.notif([{ identifier: "default", text: "Activate" }, { identifier: "0", text: "Reply", invoke: () => ran++ }]) })
            wait(300)
            press(card, host.button(card, "Reply"))
            compare(ran, 1)
            compare(host.actionRan, 1)
            compare(host.viewed, 0)
            compare(host.dismissed, 1)
        }

        function test_list_click_marks_read_and_view_is_a_button() {
            const live = host.notif([{ identifier: "default", text: "Show" }, { identifier: "open", text: "Open" }])
            const row = createTemporaryObject(rowComp, host, { live: live })
            wait(50)
            compare(labels(row.buttons), ["View", "Open"])
            mouseClick(row, 200, 12)
            compare(host.opened, 1)
            compare(host.viewed, 0, "a click on the row does not go to the source")
            press(row, host.button(row, "View"))
            compare(host.viewed, 1)
            press(row, host.button(row, "Open"))
            compare(host.invoked, ["open"])
        }
        function test_list_has_no_buttons_once_the_app_let_go_or_the_screen_is_shared() {
            const row = createTemporaryObject(rowComp, host, { canOpenApp: true })
            compare(row.buttons.length, 0, "not live: nothing to press")
            row.live = host.notif([{ identifier: "default", text: "Show" }])
            compare(labels(row.buttons), ["View"])
            row.hideText = true
            compare(row.buttons.length, 0)
        }
    
        function test_more_than_three_buttons_fold_into_options() {
            const card = createTemporaryObject(cardComp, host)
            let ran = []
            const act = (id, text) => ({ identifier: id, text: text, invoke: () => { ran = ran.concat([id]) } })
            card.notif = host.notif([act("default", "Open"), act("reply", "Reply"), act("mute", "Mute"), act("read", "Mark read"), act("block", "Block")])
            wait(50)
            verify(host.button(card, "View") !== null && host.button(card, "Reply") !== null, "View and the first app button stay on the row")
            const opts = host.button(card, "Options")
            verify(opts !== null && opts.visible, "the rest are under Options")
            verify(host.button(card, "Mute") === null, "not shown until Options is opened")
            let p = card.mapFromItem(opts, opts.width / 2, opts.height / 2)
            mouseMove(card, p.x, p.y); mouseClick(card, p.x, p.y)
            compare(host.dismissed, 0, "opening Options keeps the card")
            verify(card.busy, "an open Options list holds the card open")
            card.height = Qt.binding(() => card.implicitHeight); wait(50)      // (its place in the zone does this; what is past its height is not drawn)
            const mute = host.button(card, "Mute")
            verify(mute !== null && host.button(card, "Block") !== null)
            p = card.mapFromItem(mute, mute.width / 2, mute.height / 2)
            mouseMove(card, p.x, p.y); mouseClick(card, p.x, p.y)
            compare(ran, ["mute"])
            compare(host.dismissed, 1)
        }
        function test_three_buttons_need_no_options() {
            const card = createTemporaryObject(cardComp, host)
            const act = (id, text) => ({ identifier: id, text: text, invoke: () => {} })
            card.notif = host.notif([act("default", "Open"), act("reply", "Reply"), act("mute", "Mute")])
            wait(50)
            verify(host.button(card, "Mute") !== null)
            const opts = host.button(card, "Options")
            verify(opts === null || !opts.visible)
        }
}
}
