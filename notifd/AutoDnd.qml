import QtQuick
import Quickshell
import Quickshell.Io

// Automatic Do Not Disturb: watches for a full-screen window and for screen sharing, and sets shell.auto through shell.setAuto().
// On Plasma: a KWin script (full screen) and KWin's capture streams in PipeWire (sharing). On Hyprland: its own events
// (HyprlandWatch.qml), and the portal's streams in PipeWire for a window shared through it.
Scope {
    id: autoDnd
    required property var shell          // cfg, auto, setAuto(), screens.hypr
    readonly property bool watching: shell.cfg.autoDnd.watch !== false      // off in tests, which drive the state by hand
    readonly property var hypr: shell.screens ? shell.screens.hypr : null
    readonly property bool onHyprland: shell.screens ? shell.screens.hyprland : false
    property var readers: []              // programs reading a KWin screen capture right now
    // captures that do not count: the desktop's own (Plasma draws the taskbar's and task switcher's window previews from
    // short-lived captures, read by plasmashell), and programs in autoDnd.ignoreCaptureBy (an assistant, a support tool you trust)
    readonly property var ignored: ["plasmashell"].concat((shell.cfg.autoDnd.ignoreCaptureBy || []).map(x => String(x).toLowerCase()))
    readonly property bool pwShare: readers.some(r => ignored.indexOf(r.toLowerCase()) < 0)
    readonly property bool shareNow: pwShare || (hypr !== null && hypr.screencast === true)
    readonly property bool hyprFull: hypr !== null && hypr.fullscreen === true
    onShareNowChanged: apply()
    onHyprFullChanged: apply()
    // also when a setting is turned back on during a share or a full-screen window (the values above do not change then)
    Connections { target: autoDnd.shell; function onCfgChanged() { autoDnd.apply() } }
    function apply() {
        if (!watching) return
        if (shell.cfg.autoDnd.screenShare) shell.setAuto("share", shareNow)
        if (shell.cfg.autoDnd.fullscreen && hypr !== null) shell.setAuto("fullscreen", hyprFull)
    }

    // Full-screen state comes from a small KWin script (installed by `notify autodnd`) that logs
    // "notifd-autodnd: fullscreen=1|0". We follow that line in the journal. journald stamps the
    // sending unit itself, so other apps cannot fake it.
    Process {
        id: kwinWatch
        command: ["journalctl", "--user", "-b", "-u", "plasma-kwin_wayland.service", "-n", "1", "-f", "-o", "cat", "--grep", "notifd-autodnd: fullscreen="]
        stdout: SplitParser {
            onRead: line => {
                const m = /notifd-autodnd: fullscreen=([01])/.exec(line)
                if (m) autoDnd.shell.setAuto("fullscreen", m[1] === "1")
            }
        }
    }
    // Screen sharing: a PipeWire video stream produced by KWin means something is capturing the screen. `notify share-watch`
    // follows `pw-dump --monitor`, so a share is seen the moment its stream appears, not on a poll, and prints a JSON list of
    // the programs reading those streams whenever that list changes. [] = none.
    readonly property string notifyBin: Quickshell.env("NOTIFI_BIN") || "notify"
    Process {
        id: shareWatch
        command: [autoDnd.notifyBin, "share-watch"]
        stdout: SplitParser {
            onRead: line => {
                let r = []
                try { r = JSON.parse(line) } catch (e) {}
                autoDnd.readers = Array.isArray(r) ? r.map(String) : []
            }
        }
    }
    // the keep-alive below runs only while a watcher is wanted, or while there is something left to turn off
    // (a watcher still running, an auto hold still set after its setting was turned off)
    readonly property bool needFull: shell.cfg.autoDnd.fullscreen === true && !onHyprland
    readonly property bool needShare: shell.cfg.autoDnd.screenShare === true
    readonly property bool tidyUp: kwinWatch.running || shareWatch.running || shell.auto.fullscreen || shell.auto.share
    Timer {
        // keeps the watchers alive (respawns journalctl or pw-dump if one ever exits); idle when auto-DnD is off
        interval: 4000; running: autoDnd.watching && (autoDnd.needFull || autoDnd.needShare || autoDnd.tidyUp)
        repeat: true; triggeredOnStart: true
        onTriggered: {
            const s = autoDnd.shell
            if (s.cfg.autoDnd.watch === false) return      // watchers off (tests drive the state by hand)
            if (s.cfg.autoDnd.fullscreen && !kwinWatch.running && !autoDnd.onHyprland) kwinWatch.running = true
            if (s.cfg.autoDnd.screenShare && !shareWatch.running) shareWatch.running = true
            if (!s.cfg.autoDnd.screenShare && shareWatch.running) shareWatch.running = false
            if (!autoDnd.needFull && kwinWatch.running) kwinWatch.running = false
            if (!s.cfg.autoDnd.fullscreen && s.auto.fullscreen) s.setAuto("fullscreen", false)
            if (!s.cfg.autoDnd.screenShare && s.auto.share) s.setAuto("share", false)
        }
    }
}
