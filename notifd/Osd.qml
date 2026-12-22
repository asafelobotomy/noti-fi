pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland

// The on-screen display: the small confirmation pill ("Do Not Disturb on", config errors), or a level (volume, mic, brightness)
// sent over the control socket by a desktop shell. On the screen Screens.qml picks (Hyprland: the focused monitor). Click-through.
PanelWindow {
    id: osd
    required property var root          // the daemon (shell.qml): configuration, screens, and what to show
    readonly property var level: root.osdLevel          // {kind, value, max, muted} or null for the pill
    readonly property var theme: root.cfg.theme
    screen: root.screens.osd
    anchors { top: level === null; bottom: level !== null }      // no left/right anchor: centred horizontally
    margins { top: 48; bottom: 96 }
    implicitWidth: Math.max(300, (level === null ? pill.width : bar.width) + 8)
    implicitHeight: level === null ? 52 : 64
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "notifd-osd"
    color: "transparent"
    visible: root.screens.osd !== null && up      // (not its own `screen`, which changes as it shows: a loop)
    property bool up: false                     // on screen, until it has faded out
    // it fades, and slides a little from the edge it is near; the pill and the level are at two ends of the screen, so one that
    // replaces the other just takes its turn (fading the first out would show it at the other's end)
    Ease { id: shownNow; onDone: if (value === 0) osd.up = false }
    Connections {
        target: osd.root
        function onOsdShownChanged() {
            if (osd.root.osdShown) { osd.up = true; shownNow.glide(1, osd.root.motion.base) }
            else shownNow.glide(0, osd.root.motion.base, Easing.InCubic)
        }
    }
    readonly property real slide: root.motion.slides ? 10 * (1 - shownNow.value) : 0
    // the bar moves from one level to the next, but not up from the last one shown, nor from the volume to the brightness
    property string barKind: ""
    Ease { id: filled }
    onLevelChanged: {
        if (!root.osdShown) shownNow.snap(0)
        const to = level ? Math.max(0, Math.min(1, level.value / level.max)) : 0
        if (level && root.osdShown && level.kind === barKind) filled.glide(to, root.motion.fast)
        else filled.snap(to)
        barKind = level ? level.kind : ""
    }
    mask: Region {}                             // click-through

    Rectangle {
        id: pill
        anchors.centerIn: parent
        width: pillText.implicitWidth + 56
        height: 44
        radius: Math.min(height / 2, osd.theme.radius ?? 12)
        color: osd.theme.card
        border.width: 1
        border.color: osd.theme.border
        anchors.verticalCenterOffset: -osd.slide
        visible: osd.level === null
        opacity: shownNow.value

        Rectangle {
            width: 10; height: 10; radius: 5
            anchors { left: parent.left; leftMargin: 20; verticalCenter: parent.verticalCenter }
            color: root.osdColor
        }
        Text {
            id: pillText
            anchors { left: parent.left; leftMargin: 40; verticalCenter: parent.verticalCenter }
            text: root.osdText
            textFormat: Text.PlainText
            color: osd.theme.text
            font.pixelSize: 14
            font.weight: Font.DemiBold
        }
    }

    // a level: an icon, a bar, and the percentage
    Rectangle {
        id: bar
        readonly property real frac: osd.level ? Math.max(0, Math.min(1, osd.level.value / osd.level.max)) : 0
        readonly property bool muted: osd.level ? osd.level.muted === true : false
        readonly property string icon: {
            const l = osd.level
            if (!l) return ""
            if (l.kind === "brightness") return "display-brightness"
            if (l.kind === "mic") return bar.muted ? "microphone-sensitivity-muted" : "audio-input-microphone"
            return bar.muted || bar.frac === 0 ? "audio-volume-muted" : bar.frac < 0.34 ? "audio-volume-low" : bar.frac < 0.67 ? "audio-volume-medium" : "audio-volume-high"
        }
        anchors.centerIn: parent
        width: 300
        height: 52
        radius: Math.min(height / 2, osd.theme.radius ?? 12)
        color: osd.theme.card
        border.width: 1
        border.color: osd.theme.border
        anchors.verticalCenterOffset: osd.slide
        visible: osd.level !== null
        opacity: shownNow.value

        Image {
            id: icon
            anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter }
            width: 22; height: 22
            sourceSize: Qt.size(22, 22)
            source: bar.icon === "" ? "" : Quickshell.iconPath(bar.icon, true) || (osd.level.kind === "brightness" ? Quickshell.iconPath("brightness-high", true) || Quickshell.iconPath("display-brightness-symbolic", true) : "")
        }
        Rectangle {          // the track
            id: track
            anchors { left: icon.right; leftMargin: 12; right: pct.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
            height: 6
            radius: 3
            color: osd.theme.button ?? "#272a36"
            Rectangle {
                width: parent.width * filled.value
                height: parent.height
                radius: 3
                color: bar.muted ? (osd.theme.subtext ?? "#b9bccb") : root.osdColor
            }
        }
        Text {
            id: pct
            anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
            width: 40
            horizontalAlignment: Text.AlignRight
            text: bar.muted ? "off" : Math.round(bar.frac * 100) + "%"
            textFormat: Text.PlainText
            color: osd.theme.text
            font.pixelSize: 14
            font.weight: Font.DemiBold
        }
    }
}
