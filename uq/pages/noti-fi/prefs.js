.pragma library
.import "uq-page.js" as UqPage
// How the settings of the rules file are laid out on the page, and how each one is shown and sent: no Qt calls, so Node can test
// it (tests/uq/prefs.test.mjs). A row is {key, label, kind, hint?, ...}; `kind` picks the control in PrefRow.qml:
//   switch   on / off                         choice   one of the CLI's values, each with a plain name (`labels`)
//   number   a whole number from..to (`unit`) seconds  a time; the file holds milliseconds
//   percent  a slider; the file holds 0.1..1  color    a #hex colour with a swatch
//   text     anything typed                   timer    the three ways a popup shows its time left, any together
//   follow   uQ's theme: auto, or off         place    where a group's popups show (one row per group, from the file)
//   group    one of the file's groups         screen   the first screen, the one in use, or a screen's name
// The CLI says each setting's type, default and allowed values (`notify config show --json`); this only names them.

/// The popup sounds offered: "" picks by the notification; the rest are sound names every uQ pack has.
var SOUNDS = ["", "message-new-instant", "message-new-email", "dialog-information", "bell", "complete"];
var SOUND_LABELS = { "": "Matches the notification", "message-new-instant": "Message", "message-new-email": "Email",
    "dialog-information": "Information", "bell": "Bell", "complete": "Done" };

var PLACES = {
    "top-left": "Top left", "top-center": "Top centre", "top-right": "Top right",
    "middle-left": "Middle left", "center": "Centre", "middle-right": "Middle right",
    "bottom-left": "Bottom left", "bottom-center": "Bottom centre", "bottom-right": "Bottom right",
    "free": "A place set in noti-fi"
};

/// The Popups tab: where popups show, how long, how many, and their sound.
var POPUPS = [
    { id: "place", title: "Where popups show", icon: "view-grid", help: "Each group of notifications has its own place on the screen. Rules decide which group a notification joins.", rows: [
        { key: "zones", kind: "place" },
        { key: "screen", label: "Screen", icon: "video-display", kind: "screen" },
        { key: "margin", label: "Gap from the screen edge", icon: "transform-move", kind: "number", unit: "px", from: 0, to: 200, step: 2 },
        { key: "spacing", label: "Gap between popups", icon: "distribute-vertical", kind: "number", unit: "px", from: 0, to: 100, step: 2 }
    ] },
    { id: "popups", title: "How long and how many", icon: "window", help: "An app can ask for its own time, and a rule can set one.", rows: [
        { key: "defaultTimeout", label: "A popup stays for", icon: "chronometer", kind: "seconds", hint: "0 keeps it until you close it." },
        { key: "maxVisible", label: "Popups at once, per group", icon: "view-list-details", kind: "number", from: 0, to: 20, step: 1, hint: "The rest wait their turn. 0 shows them all." },
        { key: "theme.stack", label: "Stack popups from the same app", icon: "view-group", kind: "switch", hint: "They share one place with a count. Click the stack to see them all." },
        { key: "width", label: "Popup width", icon: "zoom-fit-width", kind: "number", unit: "px", from: 200, to: 1200, step: 10 },
        { key: "defaultZone", label: "Group for anything no rule places", icon: "view-grid", kind: "group" }
    ] },
    { id: "sound", title: "Sound", icon: "audio-volume-high", help: "The sound a popup plays as it arrives.", rows: [
        { key: "sound.enabled", label: "Play a sound", icon: "audio-volume-high", kind: "switch" },
        { key: "sound.defaultName", label: "Sound", icon: "audio-x-generic", kind: "choice", values: SOUNDS, labels: SOUND_LABELS, hint: "Matching the notification, urgent ones, emails, calls, devices and finished downloads each sound different. Which sounds play, and how loud, is in Sound › Sounds.", needs: { key: "sound.enabled", value: true } }
    ] }
];

/// The Appearance tab: shape, motion, colours and text.
var APPEARANCE = [
    { id: "shape", title: "Shape and layout", icon: "view-list-details", help: "A pill is one slim line: the icon, the app, the title, View and a close button. It opens into the full card.", rows: [
        { key: "theme.popupStyle", label: "Show popups as", icon: "preferences-desktop-notification", kind: "choice", labels: { card: "Full cards", pill: "Slim pills" } },
        { key: "theme.pillExpand", label: "A pill opens", icon: "zoom-in", kind: "choice", labels: { hover: "When the pointer rests on it", click: "When you click it" }, needs: { key: "theme.popupStyle", value: "pill" } },
        { key: "theme.stackOpenPills", label: "Open a stack of pills as full cards", icon: "view-group", kind: "switch", hint: "When you open a stack, its pills show their full cards. Open all and Pills on the stack switch between the two.", needs: { key: "theme.popupStyle", value: "pill" } },
        { key: "theme.density", label: "Spacing", icon: "format-line-spacing-normal", kind: "choice", labels: { comfortable: "Comfortable", compact: "Compact" }, hint: "Compact uses a smaller icon and less room around the text." },
        { key: "theme.bodyLines", label: "Lines of text", icon: "format-justify-left", kind: "number", from: 0, to: 10, step: 1, hint: "How much of a notification's text a popup shows. 0 shows the title only." }
    ] },
    { id: "motion", title: "Motion and time left", icon: "chronometer", help: "How a popup arrives, and how it shows the time it has left. Appearing at once turns the other animations off too.", rows: [
        { key: "theme.motion", label: "A popup arrives by", icon: "media-playback-start", kind: "choice", labels: { slide: "Sliding in", fade: "Fading in", none: "Appearing at once" } },
        { key: "theme.timerStyle", label: "Show the time left as", icon: "chronometer", kind: "timer" }
    ] },
    { id: "appearance", title: "Colours", icon: "preferences-desktop-theme", help: "Popups and the list follow uQ's theme. A colour you set here wins over the theme until you reset it.", rows: [
        { key: "theme.tokens", label: "Follow uQ's theme", icon: "preferences-desktop-theme", kind: "follow" },
        { key: "theme.opacity", label: "Background opacity", icon: "contrast", kind: "percent", hint: "Text stays solid." },
        { key: "theme.card", label: "Background", icon: "preferences-desktop-color", kind: "color" },
        { key: "theme.border", label: "Border", icon: "draw-rectangle", kind: "color" },
        { key: "theme.text", label: "Text", icon: "format-text-color", kind: "color" },
        { key: "theme.subtext", label: "Secondary text", icon: "format-text-color", kind: "color" },
        { key: "theme.button", label: "Buttons", icon: "preferences-desktop-color", kind: "color" },
        { key: "theme.buttonHover", label: "Buttons under the pointer", icon: "input-mouse", kind: "color" }
    ] },
    { id: "text", title: "Text and corners", icon: "preferences-desktop-font", help: "Left alone, these follow uQ's theme too.", rows: [
        { key: "theme.fontFamily", label: "Font", icon: "preferences-desktop-font", kind: "text", hint: "A font's name. Empty uses the theme's font." },
        { key: "theme.fontSize", label: "Text size", icon: "format-font-size-more", kind: "number", unit: "px", from: 6, to: 48, step: 1 },
        { key: "theme.radius", label: "Corner radius", icon: "draw-rectangle", kind: "number", unit: "px", from: 0, to: 40, step: 1 }
    ] }
];

/// The card on the History tab for the list the tray icon opens.
var LIST = [
    { id: "list", title: "Notification list", icon: "view-list-text", help: "The list that the tray icon opens.", rows: [
        { key: "center.anchor", label: "The list opens at", icon: "transform-move", kind: "choice", labels: PLACES },
        { key: "center.keep", label: "Notifications it keeps ready", icon: "view-list-details", kind: "number", from: 0, to: 1000, step: 10, hint: "Their buttons still work from the list. 0 keeps none." },
        { key: "transfer.chart", label: "Download and transfer chart", icon: "view-statistics", kind: "choice", labels: { bars: "Bars", line: "Line", heatmap: "Heat map" } },
        { key: "transfer.open", label: "Show the chart as soon as a popup opens", icon: "view-statistics", kind: "switch", hint: "Without it, the chart button on a download's popup shows it." }
    ] }
];

var ALL = POPUPS.concat(APPEARANCE, LIST);
var TIMERS = [{ id: "line", label: "Line" }, { id: "circle", label: "Ring" }, { id: "frame", label: "Frame" }];

/// Every fixed setting key the cards show (a test compares this with logic.PREF_KEYS, so no setting is left without a row).
function keys() {
    var out = [];
    for (var i = 0; i < ALL.length; ++i)
        for (var j = 0; j < ALL[i].rows.length; ++j)
            if (ALL[i].rows[j].kind !== "place")
                out.push(ALL[i].rows[j].key);
    return out;
}

/// A card's rows with the `place` row replaced by one row per group of the file: {key: "zones.<id>.anchor", label, kind: "choice"}.
function rowsOf(card, byKey) {
    var out = [];
    for (var i = 0; i < card.rows.length; ++i) {
        var r = card.rows[i];
        if (r.kind !== "place") {
            out.push(r);
            continue;
        }
        var ks = Object.keys(byKey || {}).filter(function (k) { return k.indexOf("zones.") === 0; }).sort();
        for (var j = 0; j < ks.length; ++j)
            out.push({ key: ks[j], label: (byKey[ks[j]].label || capital(ks[j].split(".")[1])) + " popups", icon: "transform-move", kind: "choice", labels: PLACES, fixed: true });
    }
    return out;
}

function capital(s) {
    return s.charAt(0).toUpperCase() + s.slice(1);
}

// ------------------------------------------------------------ choices

/// The values a choice row offers: the CLI's, the groups', or the two screens, plus the current value when it is none of them.
function choiceValues(row, pref, zones) {
    var out = [];
    if (row.kind === "group")
        out = (zones || []).map(function (z) { return z.id; });
    else if (row.kind === "screen")
        out = ["", "focused"];
    else if (row.values)
        out = row.values.slice();
    else if (pref)
        out = pref.choices.slice();
    if (pref && typeof pref.value === "string" && out.indexOf(pref.value) < 0)
        out.push(pref.value);
    return out;
}

function choiceText(row, value, zones) {
    if (row.kind === "screen")
        return value === "" ? "The first screen" : value === "focused" ? "The screen you are using" : value;
    if (row.kind === "group") {
        for (var i = 0; i < (zones || []).length; ++i)
            if (zones[i].id === value)
                return zones[i].label;
        return value;
    }
    return row.labels && Object.prototype.hasOwnProperty.call(row.labels, value) ? row.labels[value] : value;
}

function choiceTexts(row, pref, zones) {
    return choiceValues(row, pref, zones).map(function (v) { return choiceText(row, v, zones); });
}

function choiceIndex(row, pref, zones) {
    return pref ? choiceValues(row, pref, zones).indexOf(pref.value) : -1;
}

// ------------------------------------------------------------ numbers

/// A time in the spin box: half seconds, so 13 is 6.5 s. The file holds milliseconds.
function secondsToSpin(ms) {
    return typeof ms === "number" && ms > 0 ? Math.max(1, Math.round(ms / 500)) : 0;
}

function spinToSeconds(n) {
    return String(Math.max(0, Math.round(n)) * 500);
}

function secondsText(n) {
    return String(n / 2);
}

/// What was typed in the time box as a spin value, or -1 when it isn't a time.
function secondsFromText(text) {
    var t = String(text).trim();
    return /^[0-9]{1,3}([.,][0-9])?$/.test(t) ? Math.round(parseFloat(t.replace(",", ".")) * 2) : -1;
}

/// The slider's 10..100 for the file's 0.1..1, and back as the words the CLI takes ("0.85").
function percentOf(value) {
    return typeof value === "number" ? Math.max(10, Math.min(100, Math.round(value * 100))) : 100;
}

function percentToValue(p) {
    return String(Math.max(10, Math.min(100, Math.round(p))) / 100);
}

function clampNumber(row, n) {
    return Math.max(row.from, Math.min(row.to, Math.round(n)));
}

// ------------------------------------------------------------ time left, theme

/// Whether one way of showing the time left is on in "line,circle".
function timerHas(value, id) {
    return typeof value === "string" && value.split(",").indexOf(id) >= 0;
}

/// The setting after switching one way on or off: the ways that are on, in a fixed order, or "none".
function timerWith(value, id, on) {
    var out = [];
    for (var i = 0; i < TIMERS.length; ++i) {
        var t = TIMERS[i].id;
        if (t === id ? on : timerHas(value, t))
            out.push(t);
    }
    return out.length > 0 ? out.join(",") : "none";
}

/// True while popups take their colours from a theme ("auto", or a tokens file).
function follows(value) {
    return typeof value === "string" && value !== "" && value !== "off";
}

/// A colour as Qt reads it, or "" when the text isn't one (#rgb, #rrggbb or #aarrggbb).
function swatch(text) {
    return /^#([0-9a-fA-F]{3}|[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(String(text)) ? String(text) : "";
}

/// Whether a row can be changed now: the setting it depends on has the value it needs (a pill's opening needs pills).
function met(row, byKey) {
    if (!row.needs)
        return true;
    var p = byKey ? byKey[row.needs.key] : null;
    return !!p && p.value === row.needs.value;
}

// ------------------------------------------------------------ what the theme gives

/// The settings uQ's theme fills in while popups follow it, and where each is in the theme (notifd/Tokens.qml reads the same).
var THEMED = {
    "theme.card": ["colors", "surface"], "theme.border": ["colors", "border"], "theme.text": ["colors", "text"],
    "theme.subtext": ["colors", "text_muted"], "theme.button": ["colors", "surface_alt"], "theme.buttonHover": ["colors", "overlay"],
    "theme.fontFamily": ["fonts", "ui"], "theme.fontSize": ["fonts", "size"], "theme.radius": ["ui", "radius"]
};

/// What uQ's theme gives a setting, or undefined when it gives none (not a themed setting, or a value notifd would not take).
function themeValue(key, theme) {
    var at = THEMED[key];
    var part = at && theme ? theme[at[0]] : null;
    var v = part ? part[at[1]] : undefined;
    if (at && at[0] === "colors")
        return typeof v === "string" && /^#([0-9a-fA-F]{3}|[0-9a-fA-F]{6})$/.test(v) ? v : undefined;
    if (key === "theme.fontFamily")
        return typeof v === "string" && v.length > 0 && v.length < 100 ? v : undefined;
    if (key === "theme.fontSize")
        return typeof v === "number" && v >= 6 && v <= 40 ? v : undefined;
    if (key === "theme.radius")
        return typeof v === "number" && v >= 0 && v <= 40 ? v : undefined;
    return undefined;
}

/// The value a popup really has while the file leaves a themed setting alone: the theme's. Undefined when the file's own value holds.
function fromTheme(pref, byKey, theme) {
    if (!pref || pref.set || !byKey || !byKey["theme.tokens"] || !follows(byKey["theme.tokens"].value))
        return undefined;
    return themeValue(pref.key, theme);
}

/// Whether Reset has anything to undo: the file sets the value to something other than what leaving it alone would give.
function resettable(row, pref, byKey, theme) {
    if (!pref || !pref.set || row.fixed === true)
        return false;
    var rest = byKey && byKey["theme.tokens"] && follows(byKey["theme.tokens"].value) ? themeValue(pref.key, theme) : undefined;
    return JSON.stringify(pref.value) !== JSON.stringify(rest !== undefined ? rest : pref["default"]);
}

// ------------------------------------------------------------ changed settings

/// What Reset puts a row back to, in words.
function defaultWords(row, pref, byKey, theme, zones) {
    var themes = byKey && byKey["theme.tokens"] && follows(byKey["theme.tokens"].value);
    if (themes && themeValue(pref.key, theme) !== undefined)
        return "From uQ's theme";
    var d = pref["default"];
    switch (row.kind) {
    case "choice": case "group": case "screen":
        return choiceText(row, d === null || d === undefined ? "" : d, zones);
    case "follow":
        return follows(d) ? "On" : "Off";
    case "percent":
        return percentOf(d) + "%";
    case "seconds":
        return secondsText(secondsToSpin(d)) + " seconds";
    case "number":
        return d + (row.unit ? " " + row.unit : "");
    case "timer":
        var on = TIMERS.filter(function (t) { return timerHas(d, t.id); }).map(function (t) { return t.label; });
        return on.length > 0 ? on.join(", ") : "None";
    }
    return UqPage.defaultWords(d);
}

/// The settings the file sets to something else than their default, {key: the default in words}: Settings marks their rows.
function changedRows(byKey, theme, zones) {
    var out = {};
    for (var i = 0; i < ALL.length; ++i)
        for (var j = 0; j < ALL[i].rows.length; ++j) {
            var row = ALL[i].rows[j], pref = byKey ? byKey[row.key] : null;
            if (pref && resettable(row, pref, byKey, theme))
                out[row.key] = defaultWords(row, pref, byKey, theme, zones);
        }
    return out;
}
