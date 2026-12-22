// The settings of the rules file: the Popups and Appearance tabs, and the list card on the History tab.
import QtQuick
import QtTest

PageHarness {
    id: root

    TestCase {
        id: tc
        name: "SettingsTabs"
        when: windowShown

        function init() {
            root.reset();
        }

        function sent() {
            return root.runs("config-set").map(c => c[2]);
        }

        /// The file now holds these values, and the page is told it changed.
        function file(changes) {
            root.fakeCtx.commands = Object.assign({}, root.fakeCtx.commands, { config: root.config(changes) });
            root.fakeCtx.change("config");
        }

        function test_each_tab_shows_its_cards_and_the_file() {
            root.tab("Popups");
            for (const card of ["Where popups show", "How long and how many", "Sound"])
                verify(root.shown(card) !== null, card);
            compare(root.named("number-width").value, 380);
            compare(root.named("number-maxVisible").value, 7);
            compare(root.named("number-defaultTimeout").value, 12, "6000 ms is 6 s, in half seconds");
            compare(root.named("number-defaultTimeout").textFromValue(13), "6.5");
            compare(root.named("choice-zones.personal.anchor").currentText, "Top right");
            compare(root.named("choice-zones.system.anchor").currentText, "Bottom right");
            compare(root.named("choice-screen").currentText, "The first screen");
            compare(root.named("choice-defaultZone").currentText, "Personal");
            verify(root.named("reset-maxVisible").wanted, "a setting the file sets has Reset");
            verify(!root.named("reset-width").wanted, "a default has none");
            verify(!root.named("reset-zones.personal.anchor").wanted, "a group always has a place");
            root.tab("Appearance");
            for (const card of ["Shape and layout", "Motion and time left", "Colours", "Text and corners"])
                verify(root.shown(card) !== null, card);
            compare(root.named("choice-theme.popupStyle").currentText, "Full cards");
            compare(root.named("choice-theme.motion").currentText, "Sliding in");
            compare(root.named("slider-theme.opacity").value, 100);
            compare(root.named("field-theme.card").text, "#101010");
            verify(root.named("reset-theme.card").wanted);
            verify(root.named("switch-theme.tokens").checked, "uQ's theme is followed");
            root.tab("History");
            verify(root.shown("Notification list") !== null);
            compare(root.named("choice-center.anchor").currentText, "Top left");
            compare(root.named("choice-center.anchor").count, 9, "the list has no free place");
            compare(sent().length, 0, "looking changes nothing");
        }

        function test_changed_settings_are_listed_with_their_default() {
            const page = root.pageLoader.item;
            compare(page.changedSettings["theme.card"] !== undefined, root.named("reset-theme.card") === null || root.named("reset-theme.card").wanted);
            verify(page.changedSettings["maxVisible"] !== undefined);
            verify(page.changedSettings["width"] === undefined);
            page.resetSetting("maxVisible");
            tryVerify(() => root.runs("config-reset").length === 1);
            compare(root.runs("config-reset")[0][2], ["maxVisible"]);
        }

        function test_a_number_is_sent_once_it_settles() {
            root.tab("Popups");
            const width = root.named("number-width");
            width.value = 410;
            width.valueModified();
            width.value = 420;
            width.valueModified();
            tryVerify(() => sent().length === 1);
            compare(sent()[0], ["width", "420"]);
            file({ width: 420 });
            tryVerify(() => root.pageLoader.item.idle);
            tryCompare(width, "value", 420);
            const time = root.named("number-defaultTimeout");
            time.value = 13;
            time.valueModified();
            tryVerify(() => sent().length === 2);
            compare(sent()[1], ["defaultTimeout", "6500"]);
        }

        function test_choices_send_the_words_the_program_takes() {
            root.tab("Appearance");
            verify(!root.named("choice-theme.pillExpand").enabled, "a pill's opening needs pills");
            root.choose(root.named("choice-theme.popupStyle"), 1);
            tryVerify(() => sent().length === 1);
            compare(sent()[0], ["theme.popupStyle", "pill"]);
            file({ "theme.popupStyle": "pill" });
            tryVerify(() => root.named("choice-theme.pillExpand").enabled);
            compare(root.named("choice-theme.popupStyle").currentText, "Slim pills");
            root.choose(root.named("choice-theme.motion"), 2);
            tryVerify(() => sent().length === 2);
            compare(sent()[1], ["theme.motion", "none"]);
            root.tab("Popups");
            tryVerify(() => root.pageLoader.item.idle);
            root.choose(root.named("choice-zones.system.anchor"), 7);
            tryVerify(() => sent().length === 3);
            compare(sent()[2], ["zones.system.anchor", "bottom-center"]);
            tryVerify(() => root.pageLoader.item.idle);
            root.choose(root.named("choice-screen"), 1);
            tryVerify(() => sent().length === 4);
            compare(sent()[3], ["screen", "focused"]);
            file({ screen: "focused" });
            tryCompare(root.named("choice-screen"), "currentText", "The screen you are using");
            tryVerify(() => root.pageLoader.item.idle);
            root.choose(root.named("choice-screen"), 0);
            tryVerify(() => root.runs("config-reset").length === 1);
            compare(root.runs("config-reset")[0][2], ["screen"], "the first screen is the default: the key leaves the file");
        }

        function test_the_sound_is_picked_from_a_list() {
            root.tab("Popups");
            const box = root.named("choice-sound.defaultName");
            compare(box.currentText, "Matches the notification");
            root.choose(box, 2);
            tryVerify(() => sent().length === 1);
            compare(sent()[0], ["sound.defaultName", "message-new-email"]);
        }

        function test_switches_tick_boxes_and_the_slider() {
            root.tab("Popups");
            const sound = root.named("switch-sound.enabled");
            sound.checked = false;
            sound.toggled();
            tryVerify(() => sent().length === 1);
            compare(sent()[0], ["sound.enabled", "off"]);
            root.tab("Appearance");
            tryVerify(() => root.pageLoader.item.idle);
            const follow = root.named("switch-theme.tokens");
            follow.checked = false;
            follow.toggled();
            tryVerify(() => sent().length === 2);
            compare(sent()[1], ["theme.tokens", "off"]);
            tryVerify(() => root.pageLoader.item.idle);
            const ring = root.named("timer-circle");
            ring.checked = true;
            ring.toggled();
            tryVerify(() => sent().length === 3);
            compare(sent()[2], ["theme.timerStyle", "circle"]);
            file({ "theme.timerStyle": "circle" });
            tryVerify(() => root.pageLoader.item.idle);
            const frame = root.named("timer-frame");
            frame.checked = true;
            frame.toggled();
            tryVerify(() => sent().length === 4);
            compare(sent()[3], ["theme.timerStyle", "circle,frame"]);
            tryVerify(() => root.pageLoader.item.idle);
            const opacity = root.named("slider-theme.opacity");
            opacity.value = 85;
            opacity.moved();
            tryVerify(() => sent().length === 5);
            compare(sent()[4], ["theme.opacity", "0.85"]);
        }

        function test_a_colour_is_typed_and_a_bad_one_is_never_sent() {
            root.tab("Appearance");
            const card = root.named("field-theme.card");
            root.type(card, "red");
            tryVerify(() => root.shown("Use a colour like #1d1f27.") !== null);
            compare(card.text, "#101010", "the field shows the file's colour again");
            root.type(root.named("field-theme.fontFamily"), "$(id)");
            tryVerify(() => root.shown("That has a character noti-fi doesn't take here.") !== null);
            compare(sent().length, 0);
            root.type(card, "#222233");
            tryVerify(() => sent().length === 1);
            compare(sent()[0], ["theme.card", "#222233"]);
            verify(Qt.colorEqual(root.named("swatch-theme.card").background.color, "#222233"), "the swatch shows it");
        }

        function test_reset_takes_the_setting_out_of_the_file() {
            root.tab("Popups");
            root.press(root.named("reset-maxVisible"));
            tryVerify(() => root.runs("config-reset").length === 1);
            compare(root.runs("config-reset")[0][2], ["maxVisible"]);
            compare(root.named("number-maxVisible").value, 5, "the default shows until the file is read");
            root.tab("Appearance");
            tryVerify(() => root.pageLoader.item.idle);
            file({ "theme.fontFamily": "Noto Sans" });
            tryCompare(root.named("field-theme.fontFamily"), "text", "Noto Sans");
            root.type(root.named("field-theme.fontFamily"), "");
            tryVerify(() => root.runs("config-reset").length === 2);
            compare(root.runs("config-reset")[1][2], ["theme.fontFamily"], "an emptied field is a reset");
        }

        function test_a_setting_left_to_the_theme_shows_the_themes_value() {
            root.fakeCtx.theme = { colors: { text: "#202020", error: "#c00000", border: "#44475a" }, fonts: { ui: "Inter", size: 11 }, ui: { radius: 10 } };
            root.reset();
            root.tab("Appearance");
            tryCompare(root.named("field-theme.border"), "text", "#44475a");
            compare(root.named("field-theme.card").text, "#101010", "the file's own colour wins");
            verify(root.named("reset-theme.card").wanted);
            verify(!root.named("reset-theme.border").wanted);
            compare(root.named("field-theme.fontFamily").text, "Inter");
            compare(root.named("number-theme.fontSize").value, 11);
            compare(root.named("number-theme.radius").value, 10);
            compare(root.named("field-theme.text").text, "#202020");
            file({ "theme.tokens": "off" });
            tryCompare(root.named("field-theme.border"), "text", "#2c2f3a");
            root.fakeCtx.theme = { colors: { text: "#202020", error: "#c00000" } };
        }

        function test_a_refusal_is_shown_under_its_row_and_the_control_goes_back() {
            root.fakeCtx.commands = Object.assign({}, root.fakeCtx.commands, { "config-set": { code: 1, error: "exit code 1: error: notifd refused this change (theme.opacity: too see-through); nothing was changed" } });
            root.tab("Appearance");
            const opacity = root.named("slider-theme.opacity");
            opacity.value = 10;
            opacity.moved();
            tryVerify(() => root.shown("Couldn't change this.") !== null);
            compare(opacity.value, 100);
            root.press(root.shown("Advanced details"));
            tryVerify(() => root.shownText("notifd refused this change (theme.opacity: too see-through); nothing was changed") !== null);
        }

        function test_samples_and_settings_that_cant_be_read() {
            root.tab("Appearance");
            root.press(root.named("samples-shape"));
            tryVerify(() => root.runs("preview").length === 1);
            compare(root.runs("preview")[0][2], []);
            verify(!root.named("samples-motion").visible, "one button a tab");
            tryVerify(() => root.pageLoader.item.idle);
            root.fakeCtx.commands = Object.assign({}, root.fakeCtx.commands, { config: { code: 1, error: "exit code 1: error: rules.json is not usable" } });
            root.fakeCtx.change("config");
            tryVerify(() => root.shown("Couldn't read noti-fi's preferences") !== null);
            verify(!root.named("choice-theme.popupStyle").enabled);
            root.tab("Popups");
            verify(root.shown("Couldn't read noti-fi's preferences") !== null);
        }
    }
    Component.onCompleted: root.tc = tc
}
