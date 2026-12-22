import QtQuick

// How fast noti-fi moves: uQ's three speeds, in ms, for everything it draws (popups, pills, stacks, the notification list and the
// on-screen display). All of them are 0, so everything appears, moves and leaves at once, when theme.motion is "none" or the
// desktop's tokens say "reduce motion" (uQ Settings › Accessibility writes that into tokens.json; see Tokens.qml).
QtObject {
    required property var shell          // cfg, tokens
    readonly property string arrive: shell.cfg.theme.motion ?? "slide"       // how a popup arrives: slide, fade or none
    readonly property bool still: arrive === "none" || shell.tokens.still
    readonly property bool slides: arrive === "slide" && !still
    readonly property int fast: still ? 0 : 100      // hover, and the way out
    readonly property int base: still ? 0 : 140      // a small thing opening or growing
    readonly property int slow: still ? 0 : 220      // a popup arriving, and the others making room for it
}
