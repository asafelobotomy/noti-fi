// The Health tab.
import QtQuick
import QtTest

PageHarness {
    id: root

    TestCase {
        id: tc
        name: "HealthTab"
        when: windowShown

        function init() {
            root.reset();
        }

        // ---------------------------------------------------------------- Health

        function test_check_up_runs_when_the_tab_opens() {
            compare(root.runs("doctor").length, 0, "not before the tab is shown");
            root.tab("Health");
            tryVerify(() => root.runs("doctor").length === 1);
            tryVerify(() => root.shown("2 problems to fix, 2 things to look at.") !== null);
            verify(root.shown("Tools") !== null && root.shown("Install") !== null && root.shown("Daemon") !== null);
            verify(root.shown("pw-dump: missing (screen-share detection (pipewire))") !== null);
            verify(root.shown("run: notify portal") !== null, "the hint is shown");
            root.press(root.shown("Run again"));
            tryVerify(() => root.runs("doctor").length === 2);
            root.tab("Overview");
            root.tab("Health");
            wait(50);
            compare(root.runs("doctor").length, 2, "opening the tab again doesn't run it again");
        }

        function test_check_up_failure() {
            root.fakeCtx.commands = Object.assign({}, root.fakeCtx.commands, { doctor: { error: "timed out" } });
            root.tab("Health");
            tryVerify(() => root.shown("Couldn't run the check-up") !== null);
            verify(root.shown("timed out") !== null);
        }

        function test_update_with_progress() {
            root.tab("Health");
            verify(root.shown("Update…") === null, "no update button before a newer release is found");
            root.press(root.shown("Check for updates"));
            tryVerify(() => root.shown("noti-fi 0.20.0 is available (you have 0.19.1)") !== null);
            // Cancel on the confirmation changes nothing and says nothing
            root.fakeCtx.confirms = false;
            root.press(root.shown("Update…"));
            tryVerify(() => root.fakeCtx.calls.filter(c => c[0] === "stream").length === 1);
            wait(50);
            verify(root.shown("Couldn't update noti-fi.") === null);
            root.fakeCtx.confirms = true;
            root.press(root.shown("Update…"));
            tryVerify(() => root.shown("updated to noti-fi 0.20.0. Restart the panel (noti-fi) to use it.") !== null);
            compare(root.fakeCtx.calls.filter(c => c[0] === "stream" && c[1] === "update").length, 2);
            verify(root.shown("noti-fi 0.20.0 is available (you have 0.19.1)") === null, "the old verdict is gone after an update");
        }

        function test_update_failure_and_an_unreachable_release_page() {
            root.fakeCtx.commands = Object.assign({}, root.fakeCtx.commands, { "update-check": { code: 1, error: "exit code 1: error: could not check for updates: offline" } });
            root.tab("Health");
            root.press(root.shown("Check for updates"));
            tryVerify(() => root.shown("offline") !== null || root.shown("could not check for updates: offline") !== null);
        }
    }
    Component.onCompleted: root.tc = tc
}
