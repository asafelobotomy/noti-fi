// Node tests for prefs.js: how each setting of the rules file is laid out, shown and sent.
//   node --test 'tests/uq/*.test.mjs'
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { test } from "node:test";
import { fileURLToPath } from "node:url";

import { loadLogic } from "./load-logic.mjs";
import { parseToml } from "./toml-lite.mjs";

const here = dirname(fileURLToPath(import.meta.url));
const pageDir = join(here, "../../uq/pages/noti-fi");
const logic = loadLogic(join(pageDir, "logic.js"));
const prefs = loadLogic(join(pageDir, "prefs.js"));
const manifest = parseToml(readFileSync(join(pageDir, "page.toml"), "utf8"));
const plain = (v) => JSON.parse(JSON.stringify(v));
const config = () => logic.parseConfig({ code: 0, output: JSON.parse(readFileSync(join(here, "fixtures/config.json"), "utf8")) }).byKey;
const value = new RegExp(manifest.command.find((c) => c.id === "config-set").args[1].pattern);
const row = (key) => plain(prefs.ALL).flatMap((c) => c.rows).find((r) => r.key === key);
const ZONES = [{ id: "personal", label: "Personal" }, { id: "work", label: "Work" }];

test("cards: every card has a title, an icon, a help line and rows of a known kind", () => {
  const kinds = ["switch", "choice", "number", "seconds", "percent", "color", "text", "timer", "follow", "place", "group", "screen"];
  const ids = plain(prefs.ALL).map((c) => c.id);
  assert.deepEqual(ids, ["place", "popups", "sound", "shape", "motion", "appearance", "text", "list"]);
  for (const c of plain(prefs.ALL)) {
    assert.ok(c.title && c.icon && c.help, c.id);
    assert.ok(c.rows.length >= 2 && c.rows.length <= 8, `${c.id} is a short card`);
    for (const r of c.rows) {
      assert.ok(kinds.includes(r.kind), `${r.key}: ${r.kind}`);
      if (r.kind === "number") assert.ok(Number.isInteger(r.from) && Number.isInteger(r.to) && r.step >= 1 && r.from < r.to, r.key);
      if (r.needs) assert.ok(logic.PREF_KEYS.includes(r.needs.key), `${r.key} depends on a real setting`);
    }
  }
  // the kind fits the type the CLI gives the setting, and a number's default is inside its range
  const c = config();
  const types = { switch: "bool", number: "number", seconds: "number", percent: "number", color: "color" };
  for (const k of plain(prefs.keys())) {
    const r = row(k);
    assert.equal(c[k].type, types[r.kind] ?? "text", k);
    if (r.kind === "number") assert.ok(c[k].default >= r.from && c[k].default <= r.to, `${k}'s default is in range`);
    if (r.kind === "choice") for (const v of c[k].choices) assert.ok(r.labels[v], `${k}: ${v} has a plain name`);
  }
});

test("places: a row per group of the file, named by the group, never with Reset", () => {
  const c = config();
  const rows = plain(prefs.rowsOf(prefs.POPUPS[0], c));
  assert.deepEqual(rows.map((r) => r.key), ["zones.personal.anchor", "zones.system.anchor", "screen", "margin", "spacing"]);
  assert.deepEqual(rows.slice(0, 2).map((r) => [r.label, r.kind, r.fixed]), [["personal popups", "choice", true], ["System popups", "choice", true]]);
  assert.deepEqual(plain(prefs.rowsOf(prefs.POPUPS[0], {})).map((r) => r.key), ["screen", "margin", "spacing"]);
  assert.equal(JSON.stringify(prefs.rowsOf(prefs.POPUPS[0], c)), JSON.stringify(prefs.rowsOf(prefs.POPUPS[0], config())), "the same file gives the same rows");
  const place = rows[0];
  assert.equal(prefs.choiceTexts(place, c[place.key], []).length, 10);
  assert.equal(prefs.choiceText(place, "bottom-center"), "Bottom centre");
  assert.equal(prefs.choiceIndex(place, c[place.key], []), 2);
  for (const v of prefs.choiceValues(place, c[place.key], [])) assert.deepEqual(plain(logic.prefArgs(c[place.key], v)), { args: [place.key, v] });
  assert.equal(logic.prefResetArgs(c[place.key]), null);
});

test("choices: plain names for the CLI's values, and an odd current value is still shown", () => {
  const c = config();
  assert.deepEqual(plain(prefs.choiceTexts(row("theme.popupStyle"), c["theme.popupStyle"])), ["Full cards", "Slim pills"]);
  assert.deepEqual(plain(prefs.choiceTexts(row("theme.motion"), c["theme.motion"])), ["Sliding in", "Fading in", "Appearing at once"]);
  assert.ok(!prefs.choiceValues(row("center.anchor"), c["center.anchor"]).includes("free"), "the list has no free place");
  assert.deepEqual(plain(prefs.choiceValues(row("screen"), c.screen)), ["", "focused"]);
  assert.deepEqual(plain(prefs.choiceTexts(row("screen"), { value: "DP-2", choices: [] })), ["The first screen", "The screen you are using", "DP-2"]);
  assert.deepEqual(plain(prefs.choiceTexts(row("defaultZone"), c.defaultZone, ZONES)), ["Personal", "Work"]);
  assert.deepEqual(plain(prefs.choiceValues(row("defaultZone"), { value: "gone", choices: [] }, ZONES)), ["personal", "work", "gone"]);
  assert.equal(prefs.choiceIndex(row("defaultZone"), c.defaultZone, ZONES), 0);
  assert.equal(prefs.choiceIndex(row("defaultZone"), null, ZONES), -1);
});

test("numbers: a time is shown in seconds and sent in milliseconds; opacity is a percentage", () => {
  assert.deepEqual([6000, 6500, 6200, 100, 0, -1, "x"].map(prefs.secondsToSpin), [12, 13, 12, 1, 0, 0, 0]);
  assert.deepEqual([12, 13, 0].map(prefs.spinToSeconds), ["6000", "6500", "0"]);
  assert.deepEqual([12, 13, 0].map(prefs.secondsText), ["6", "6.5", "0"]);
  assert.deepEqual(["6", "6.5", "6,5", " 10 ", "0", "", "abc", "1.25", "-1"].map(prefs.secondsFromText), [12, 13, 13, 20, 0, -1, -1, -1, -1]);
  assert.deepEqual([1, 0.85, 0.1, 0.05, 3, "x"].map(prefs.percentOf), [100, 85, 10, 10, 100, 100]);
  assert.deepEqual([100, 85, 10, 5, 300].map(prefs.percentToValue), ["1", "0.85", "0.1", "0.1", "1"]);
  assert.equal(prefs.clampNumber(row("theme.radius"), 99), 40);
  const c = config();
  for (const [key, text] of [["defaultTimeout", prefs.spinToSeconds(13)], ["theme.opacity", prefs.percentToValue(85)], ["width", "420"]]) {
    assert.deepEqual(plain(logic.prefArgs(c[key], text)), { args: [key, text] });
    assert.ok(value.test(text), text);
  }
});

test("time_left_and_theme: tick boxes make the CLI's comma list, and the theme switch sends auto or off", () => {
  assert.equal(prefs.timerWith("none", "line", true), "line");
  assert.equal(prefs.timerWith("line", "frame", true), "line,frame");
  assert.equal(prefs.timerWith("frame,line", "circle", true), "line,circle,frame", "always in one order");
  assert.equal(prefs.timerWith("line,frame", "line", false), "frame");
  assert.equal(prefs.timerWith("line", "line", false), "none");
  assert.deepEqual(["line,circle", "none", "", undefined].map((v) => prefs.timerHas(v, "circle")), [true, false, false, false]);
  const c = config();
  for (const v of ["none", "line", "line,circle,frame"]) assert.deepEqual(plain(logic.prefArgs(c["theme.timerStyle"], v)), { args: ["theme.timerStyle", v] });
  assert.deepEqual(["auto", "/home/x/tokens.json", "off", "", 3].map(prefs.follows), [true, true, false, false, false]);
  for (const v of ["auto", "off"]) assert.ok(value.test(v) && logic.prefArgs(c["theme.tokens"], v).args);
  assert.deepEqual(["#fff", "#1d1f27", "#801d1f27", "red", "#12", "#gggggg", ""].map(prefs.swatch), ["#fff", "#1d1f27", "#801d1f27", "", "", "", ""]);
});

test("needs: a setting that depends on another is only usable while that one has the value", () => {
  const c = config();
  const expand = row("theme.pillExpand");
  assert.equal(prefs.met(expand, c), false, "popups are full cards");
  assert.equal(prefs.met(expand, { ...c, "theme.popupStyle": { ...c["theme.popupStyle"], value: "pill" } }), true);
  assert.equal(prefs.met(row("width"), c), true);
  assert.equal(prefs.met(expand, {}), false);
  assert.equal(prefs.met(row("sound.defaultName"), c), true);
});

test("theme_values: a setting left to uQ's theme shows the theme's value, and Reset shows only when it would change something", () => {
  const theme = { colors: { surface: "#282a36", border: "#44475a", text: "#f8f8f2", text_muted: "#6272a4", surface_alt: "#343746", overlay: "#44475acc" }, fonts: { ui: "Inter", size: 11 }, ui: { radius: 10 } };
  assert.equal(prefs.themeValue("theme.card", theme), "#282a36");
  assert.equal(prefs.themeValue("theme.buttonHover", theme), undefined, "notifd skips an 8-digit colour too");
  assert.deepEqual(["theme.fontFamily", "theme.fontSize", "theme.radius", "width"].map((k) => prefs.themeValue(k, theme)), ["Inter", 11, 10, undefined]);
  assert.equal(prefs.themeValue("theme.card", null), undefined);
  const c = config();
  const unset = { ...c["theme.card"], set: false };
  assert.equal(prefs.fromTheme(unset, c, theme), "#282a36");
  assert.equal(prefs.fromTheme({ ...unset, set: true }, c, theme), undefined, "the file's own colour wins");
  assert.equal(prefs.fromTheme(unset, { ...c, "theme.tokens": { ...c["theme.tokens"], value: "off" } }, theme), undefined);
  // Reset: nothing to undo for a value that is the default already (the shipped file sets many), or the theme's own
  const width = c["width"];
  assert.equal(prefs.resettable(row("width"), { ...width, set: true, value: width.default }, c, theme), false);
  assert.equal(prefs.resettable(row("width"), { ...width, set: true, value: width.default + 10 }, c, theme), true);
  assert.equal(prefs.resettable(row("width"), { ...width, set: false }, c, theme), false);
  assert.equal(prefs.resettable(row("theme.card"), { ...unset, set: true, value: unset.default }, c, theme), true, "the default colour still overrides the theme");
  assert.equal(prefs.resettable(row("theme.card"), { ...unset, set: true, value: "#282a36" }, c, theme), false);
  assert.equal(prefs.resettable({ key: "zones.chat.anchor", fixed: true }, { set: true, value: "top-left", default: "top-right" }, c, theme), false);
});

test("changedRows: what the file sets to something else, with what Reset gives in words", () => {
  const c = config();
  const theme = { colors: { surface: "#282a36" } };
  for (const k of Object.keys(c)) c[k] = { ...c[k], set: false, value: c[k].default };
  assert.deepEqual(plain(prefs.changedRows(c, theme, ZONES)), {});
  const set = (key, value) => (c[key] = { ...c[key], set: true, value });
  set("width", 500);
  set("defaultTimeout", c["defaultTimeout"].default + 1000);
  set("theme.popupStyle", "pill");
  set("theme.opacity", 0.5);
  set("theme.card", "#000000");
  set("sound.enabled", !c["sound.enabled"].default);
  set("theme.timerStyle", "circle,frame");
  const out = plain(prefs.changedRows(c, theme, ZONES));
  assert.deepEqual(Object.keys(out).sort(), ["defaultTimeout", "sound.enabled", "theme.card", "theme.opacity", "theme.popupStyle", "theme.timerStyle", "width"]);
  assert.equal(out.width, "380 px");
  assert.equal(out["theme.popupStyle"], "Full cards");
  assert.equal(out["theme.opacity"], "100%");
  assert.equal(out["theme.card"], "From uQ's theme");
  assert.match(out.defaultTimeout, / seconds$/);
  assert.match(out["sound.enabled"], /^(On|Off)$/);
  assert.deepEqual(plain(prefs.changedRows({}, null, [])), {});
});
