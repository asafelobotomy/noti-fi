import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

// Sound: honours the sound-file / sound-name / suppress-sound hints, then the config's sound. The
// config's "" (the default) picks by the notification: urgent, email, call, a device, a finished
// or failed transfer, a network change each have their own sound (`autoName`). Named sounds go
// through `uqctl sound play` on uQ, so Settings › Sound › Sounds decides what plays (its pack,
// volume and switches); elsewhere canberra-gtk-play plays them from the sound theme.
Scope {
    id: sound
    required property var shell          // cfg

    readonly property string script:
        'k=$1; v=$2; ' +
        'if [ "$k" = file ]; then ' +
        '  command -v pw-play >/dev/null 2>&1 && exec pw-play "$v"; ' +
        '  command -v paplay >/dev/null 2>&1 && exec paplay "$v"; ' +
        'else ' +
        '  command -v uqctl >/dev/null 2>&1 && exec uqctl sound play "$v"; ' +
        '  command -v canberra-gtk-play >/dev/null 2>&1 && exec canberra-gtk-play -i "$v"; ' +
        'fi; exit 0'
    // Sounds playing now. A flood of notifications plays at most maxPlaying at once (the rest are skipped),
    // and each player is destroyed once it stops, whether it exited or never started.
    property int playing: 0
    readonly property int maxPlaying: 2
    Component { id: soundComp; Process { onRunningChanged: if (!running) { sound.playing--; destroy() } } }

    readonly property var byCategory: [
        ["email", "message-new-email"], ["im", "message-new-instant"], ["call", "phone-incoming-call"],
        ["device.added", "device-added"], ["device.removed", "device-removed"], ["device.error", "dialog-error"],
        ["transfer.complete", "complete-download"], ["transfer.error", "dialog-error"],
        ["network.connected", "network-connectivity-established"], ["network.disconnected", "network-connectivity-lost"],
        ["network.error", "dialog-error"], ["presence.online", "message-new-instant"]
    ]
    // The sound for a notification the app named none for: by urgency, then category
    // (freedesktop categories such as "email.arrived"), else a new message.
    function autoName(urgency, category) {
        if (urgency === "critical") return "uq-notification-urgent"
        const cat = String(category || "")
        for (const [prefix, name] of sound.byCategory)
            if (cat === prefix || cat.startsWith(prefix + ".")) return name
        return "message-new-instant"
    }

    function play(n) {
        const c = sound.shell.cfg
        if (c.sound.enabled === false) return
        const h = n.hints || {}
        if (h["suppress-sound"] === true) return
        let kind = "", val = ""
        if (h["sound-file"]) {
            val = String(h["sound-file"]).replace(/^file:\/\//, "")
            if (val.startsWith("/")) kind = "file"
        } else if (h["sound-name"]) {
            val = String(h["sound-name"])
            if (/^[A-Za-z0-9_][A-Za-z0-9._-]*$/.test(val)) kind = "name"
        } else if (c.sound.defaultName && /^[A-Za-z0-9_][A-Za-z0-9._-]*$/.test(c.sound.defaultName)) {
            kind = "name"; val = c.sound.defaultName
        } else if (!c.sound.defaultName) {
            const u = n.urgency === NotificationUrgency.Critical ? "critical" : n.urgency === NotificationUrgency.Low ? "low" : "normal"
            kind = "name"; val = sound.autoName(u, h["category"])
        }
        if (kind === "" || sound.playing >= sound.maxPlaying) return
        sound.playing++
        soundComp.createObject(sound, { command: ["sh", "-c", script, "notifd-sound", kind, val], running: true })
    }
}
