import QtQuick
import QtTest
import "../../notifd"

// The slim form of a popup (popupStyle "pill"), run offscreen: what a click on a pill does in each pillExpand mode, its View and
// close buttons, and when a pill's place on screen opens into the full card and closes again (PillSlot).
Item {
    id: host
    width: 600; height: 400

    property int dismissed: 0
    property int viewed: 0
    property int stackToggled: 0
    property int stackClosed: 0
    property int expanded: 0

    Component {
        id: pair
        Item {
            property alias card: card
            property alias pill: pill
            Popup {
                id: card
                visible: false
                width: 400; timeoutMs: 0
                notif: ({ appName: "app", summary: "Hello", body: "some <b>text</b>", actions: [], hints: {}, image: "", appIcon: "", desktopEntry: "", resident: false })
                onDismissed: host.dismissed++
                onViewed: host.viewed++
                onStackToggled: host.stackToggled++
                onStackClosed: host.stackClosed++
            }
            Pill {
                id: pill
                x: 20; y: 20; width: 400
                card: card
                onExpand: host.expanded++
            }
        }
    }
    PillSlot { id: slot; slim: true; live: true; pillHeight: 36; cardHeight: 120 }

    TestCase {
        name: "Pill"
        when: windowShown

        property var p: null
        readonly property int textX: 150     // on the title, clear of the buttons at the right end
        function press(button) { const c = p.pill.mapFromItem(button, button.width / 2, button.height / 2); mouseClick(p.pill, c.x, c.y) }

        function init() {
            host.dismissed = 0; host.viewed = 0; host.stackToggled = 0; host.stackClosed = 0; host.expanded = 0
            p = createTemporaryObject(pair, host)
            slot.byClick = false; slot.busy = false; slot.hovered = false; slot.open = false; slot.forced = false
            wait(300)                       // the slide-in
        }

        function test_a_pill_is_one_slim_line() {
            verify(p.pill.height <= 40, p.pill.height)
            verify(p.pill.height < p.card.implicitHeight)
        }
        function test_hover_mode_a_click_only_closes_it() {
            mouseClick(p.pill, textX, p.pill.height / 2)
            compare(host.dismissed, 1)
            compare(host.viewed, 0)
            compare(host.expanded, 0)
        }
        function test_click_mode_a_click_opens_the_card_and_closes_nothing() {
            p.pill.expandOnClick = true
            mouseClick(p.pill, textX, p.pill.height / 2)
            compare(host.expanded, 1)
            compare(host.dismissed, 0)
            compare(host.viewed, 0)
        }
        function test_the_close_button_closes_it_in_both_modes() {
            for (const byClick of [false, true]) {
                p.pill.expandOnClick = byClick
                press(p.pill.closeButton)
            }
            compare(host.dismissed, 2)
            compare(host.expanded, 0)
        }
        function test_no_view_button_without_somewhere_to_go() {
            compare(p.pill.viewAct, null)
        }
        function test_view_goes_to_the_source_and_closes_the_pill() {
            p.card.canOpenApp = true
            verify(p.pill.viewAct !== null)
            p.pill.expandOnClick = true
            press(p.pill.viewButton)
            compare(host.viewed, 1)
            compare(host.dismissed, 1)
            compare(host.expanded, 0)
        }
        function test_a_click_on_a_collapsed_stack_opens_the_stack() {
            p.card.stackCount = 3
            p.pill.expandOnClick = true
            mouseClick(p.pill, textX, p.pill.height / 2)
            compare(host.stackToggled, 1)
            compare(host.dismissed, 0)
            compare(host.expanded, 0)
        }
        function test_long_words_never_push_the_buttons_out() {
            p.card.canOpenApp = true
            p.card.stackCount = 3
            p.card.notif = ({ appName: "A very long application name indeed", summary: "A title far too long to fit on one slim line next to the pill's buttons, and then some more", body: "and a body that is long as well", actions: [], hints: {}, image: "", appIcon: "", desktopEntry: "", resident: false })
            wait(50)
            for (const b of [p.pill.viewButton, p.pill.closeButton]) {
                verify(b.visible)
                const r = p.pill.mapFromItem(b, 0, 0)
                verify(r.x >= 0 && r.x + b.width <= p.pill.width, "button inside the pill: " + r.x + "+" + b.width + " of " + p.pill.width)
                verify(b.width >= b.implicitWidth - 1, "button kept its size")
            }
            verify(p.pill.titleText.truncated, "the title is cut short instead")
            verify(!p.pill.bodyText.visible, "no room left for the text")
        }
        function test_short_title_leaves_room_for_the_text() {
            verify(!p.pill.titleText.truncated)
            verify(p.pill.bodyText.visible)
            verify(p.pill.bodyText.x >= p.pill.titleText.width)
        }
        function test_click_through_pills_take_no_clicks() {
            p.card.clickThrough = true
            mouseClick(p.pill, textX, p.pill.height / 2)
            press(p.pill.closeButton)
            compare(host.dismissed, 0)
        }

        function test_slot_opens_when_the_pointer_rests_and_closes_after_it_leaves() {
            tryCompare(slot, "height", 36, 1000)
            slot.hovered = true
            verify(!slot.open, "not at once")
            tryCompare(slot, "open", true, 1000)
            tryCompare(slot, "height", 120, 1000)
            slot.hovered = false
            verify(slot.open, "not at once")
            tryCompare(slot, "open", false, 1000)
            tryCompare(slot, "height", 36, 1000)
        }
        function test_slot_a_pointer_that_only_crosses_opens_nothing() {
            slot.hovered = true
            wait(40)
            slot.hovered = false
            wait(400)
            verify(!slot.open)
        }
        function test_slot_a_card_in_use_stays_open() {
            slot.hovered = true
            tryCompare(slot, "open", true, 1000)
            slot.busy = true
            slot.hovered = false
            wait(600)
            verify(slot.open, "pinned or being typed in")
            slot.busy = false
            tryCompare(slot, "open", false, 1000)
        }
        function test_slot_click_mode_ignores_the_pointer() {
            slot.byClick = true
            slot.hovered = true
            wait(400)
            verify(!slot.open)
            slot.open = true
            slot.hovered = false
            wait(600)
            verify(slot.open, "only Show less closes it")
        }
        function test_the_close_button_of_a_collapsed_stack_closes_the_stack() {
            p.card.stackCount = 3
            press(p.pill.closeButton)
            compare(host.stackClosed, 1)
            compare(host.dismissed, 0)
            p.card.stackExpanded = true          // in an opened stack it closes just this one
            press(p.pill.closeButton)
            compare(host.stackClosed, 1)
            compare(host.dismissed, 1)
        }
        function test_slot_an_opened_stack_can_show_full_cards() {
            tryCompare(slot, "height", 36, 1000)
            slot.forced = true
            verify(slot.shownOpen)
            tryCompare(slot, "height", 120, 1000)
            slot.forced = false
            tryCompare(slot, "height", 36, 1000)
        }
        // the countdown line lies on the pill's bottom edge: higher up it read as an underline under the words
        function test_the_countdown_line_keeps_clear_of_the_text() {
            p.card.timerStyle = "line"; p.card.timeoutMs = 6000
            const line = p.pill.timer.line
            verify(line.visible)
            const top = line.mapToItem(p.pill, 0, 0).y
            verify(top + line.height <= p.pill.height - p.pill.border.width + 0.01, "inside the border: " + top)
            verify(top >= p.pill.height - 4, "on the bottom edge: " + top)
            verify(line.x >= p.pill.radius - 0.01, "clear of the round end: " + line.x)
            // room between the words and the line
            verify(top - (p.pill.height + p.card.fontSize * 1.4) / 2 >= 4, "gap under the text: " + top)
        }
        function test_slot_a_full_card_is_never_a_pill() {
            slot.slim = false
            tryCompare(slot, "height", 120, 1000)
            slot.slim = true
        }
    }
}
