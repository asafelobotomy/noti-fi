import QtQuick
import QtTest
import "../../notifd"

// What noti-fi's movements are made of (Ease, Motion, PillSlot), run offscreen. How they look together on a real compositor is
// recorded by hand; these keep the promises the popups rely on.
Item {
    id: host
    width: 200; height: 200
    property int done: 0

    Ease { id: ease; onDone: host.done++ }
    QtObject {
        id: shell
        property var cfg: ({ theme: { motion: "slide" } })
        property QtObject tokens: QtObject { property bool still: false }
    }
    Motion { id: motion; shell: shell }
    PillSlot { id: body; pillHeight: 36; cardHeight: 80 }

    TestCase {
        name: "Motion"
        when: windowShown
        function init() { ease.snap(0); host.done = 0; shell.tokens.still = false; shell.cfg = { theme: { motion: "slide" } }; body.live = false; body.frozen = false; body.cardHeight = 80 }

        function test_snap_is_at_once_and_glide_takes_its_time() {
            ease.snap(5); compare(ease.value, 5); compare(ease.running, false)
            ease.glide(10, 100)
            verify(ease.value < 10, "not there yet")
            tryCompare(ease, "value", 10, 1000); tryCompare(host, "done", 1, 1000)
        }
        function test_no_time_means_at_once_and_still_says_done() {
            ease.glide(10, 0)
            compare(ease.value, 10); compare(host.done, 1)
        }
        function test_a_glide_that_is_turned_back_ends_where_it_was_sent_last() {
            ease.glide(10, 200); wait(50); ease.glide(0, 60)
            tryCompare(ease, "running", false, 1000); compare(ease.value, 0); compare(host.done, 1)
        }
        function test_the_theme_or_the_desktop_can_turn_motion_off() {
            compare(motion.still, false); compare(motion.slides, true); verify(motion.slow > 0)
            shell.tokens.still = true                 // uQ Settings: reduce motion
            compare(motion.slow, 0); compare(motion.base, 0); compare(motion.fast, 0); compare(motion.slides, false)
            shell.tokens.still = false; shell.cfg = { theme: { motion: "none" } }
            compare(motion.slow, 0)
            shell.cfg = { theme: { motion: "fade" } }
            compare(motion.slides, false); verify(motion.slow > 0)
        }
        function test_a_card_takes_its_first_height_at_once_and_grows_to_the_next() {
            body.cardHeight = 90; compare(body.height, 90)
            body.live = true; body.cardHeight = 200
            verify(body.height < 200, "growing"); tryCompare(body, "height", 200, 1000)
        }
        function test_a_card_on_its_way_out_keeps_its_height() {
            body.live = true; body.frozen = true; body.cardHeight = 20
            wait(200); compare(body.height, 80)
        }
        function test_a_popup_takes_over_from_the_height_of_the_one_before() {
            body.from(120)
            verify(body.height > 80, "starts from the old height"); tryCompare(body, "height", 80, 1000)
        }
    }
}
