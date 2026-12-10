import QtQuick
import Quickshell
import Quickshell.Io

// "View" (the way to a notification's source; see NotifButtons.qml), and bringing an app's window forward after one of its
// notification's buttons ran. The app asks the
// compositor to raise it with an xdg-activation token, but the notification server never passes one along, so Hyprland
// ignores the request or only marks the window urgent. So find the window and focus it. Hyprland only; a no-op elsewhere or
// when no window matches.
//  - Candidates for the window's class: the notification's desktop entry, app name and icon name, plus the desktop file's
//    StartupWMClass and the command it runs (read from the file), so an app whose class differs from its name still matches.
//  - The focus is sent as the Lua dispatcher (`hl.dsp.focus`) that a Lua config (uQ's hyprland.lua) understands; the older
//    `focuswindow` dispatcher is tried when that is refused.
Scope {
    id: focus
    property var names: []          // the lowercased candidates of the request being served
    property var launch: null       // the app to start when none of its windows is found (View without a "default" action)

    // A name as written and without one ".desktop": Telegram's desktop id is org.telegram.desktop, so the suffix
    // can't simply be cut off.
    function forms(s) {
        const t = String(s || "").trim()
        const bare = t.replace(/\.desktop$/i, "")
        return t === "" ? [] : (bare !== t && bare !== "" ? [t, bare] : [t])
    }
    // The installed app behind a notification, or null: by its desktop entry, else by its app name.
    function appOf(notif) {
        if (!notif) return null
        return [notif.desktopEntry, notif.appName].reduce((a, s) => a.concat(forms(s)), [])
            .map(s => DesktopEntries.heuristicLookup(s)).find(e => e && !e.noDisplay) || null
    }
    // Whether View has somewhere to go when the app sent no "default" action (a preview's sample always shows the button).
    function hasApp(notif) { return notif ? !(notif.id > 0) || appOf(notif) !== null : false }
    // View: run the app's "default" action and bring its window forward; without one, focus the app's window or start the app.
    function view(notif) {
        if (!notif || !(notif.id > 0)) return
        const a = (notif.actions || []).find(x => x.identifier === "default")
        if (a) a.invoke()
        raise(notif, a ? null : appOf(notif))
    }

    // Start an app on the session bus. Quickshell itself runs on notifd's private bus, and an app started with that
    // address (app.execute()) finds no tray, no portal and none of its own services there.
    function start(app) {
        const bus = Quickshell.env("NOTIFD_SESSION_BUS_ADDRESS")
        const rules = Quickshell.env("NOTIFD_SESSION_QT_LOGGING_RULES")
        Quickshell.execDetached({
            command: app.command,
            workingDirectory: app.workingDirectory,
            environment: {
                DBUS_SESSION_BUS_ADDRESS: bus ? String(bus) : null,
                NOTIFD_SESSION_BUS_ADDRESS: null,
                NOTIFD_BEHIND_PROXY: null,
                NOTIFI_BIN: null,
                NOTIFD_SESSION_QT_LOGGING_RULES: null,
                QT_LOGGING_RULES: rules ? String(rules) : null     // the session's, not notifd's quieter ones
            }
        })
    }

    function norm(list) {
        return list.reduce((a, s) => a.concat(focus.forms(String(s || "").toLowerCase())), [])
    }

    // `notif` is a Notification (desktopEntry, appName, appIcon); `orStart` an app to start when no window of it is found.
    function raise(notif, orStart) {
        if (!notif || meta.running || probe.running) return
        focus.launch = orStart || null
        const cands = focus.norm([notif.desktopEntry, notif.appName, notif.appIcon])
        if (cands.length === 0) return
        focus.names = cands
        const entry = String(notif.desktopEntry || "").trim()
        if (/^[A-Za-z0-9._-]+$/.test(entry)) { meta.command = ["sh", "-c", focus.metaScript, "sh", entry]; meta.running = true }
        else probe.running = true
    }

    // StartupWMClass and the executable's name from the entry's .desktop file; nothing when there is none.
    readonly property string metaScript: 'for d in "$HOME/.local/share/applications" /usr/local/share/applications /usr/share/applications ' +
        '"$HOME/.local/share/flatpak/exports/share/applications" /var/lib/flatpak/exports/share/applications; do ' +
        'f="$d/$1.desktop"; case "$1" in *.desktop) [ -f "$f" ] || f="$d/$1";; esac; if [ -f "$f" ]; then sed -n "s/^StartupWMClass=//p" "$f" | head -n 1; ' +
        'sed -n "s/^Exec=\\([^ ]*\\).*/\\1/p" "$f" | head -n 1 | sed "s|.*/||"; break; fi; done'

    // The address of the first window whose class or initial class equals a candidate (case-insensitive; a reverse-DNS
    // class also matches by its last part), or "".
    function pick(clients, cands) {
        const last = s => s.split(".").pop()
        for (const c of clients) {
            const ids = [c.class, c.initialClass].map(s => String(s || "").toLowerCase()).filter(s => s !== "")
            for (const n of cands)
                for (const id of ids)
                    if (id === n || last(id) === n || id === last(n)) return String(c.address || "")
        }
        return ""
    }

    Process {
        id: meta
        stdout: StdioCollector {
            onStreamFinished: {
                focus.names = focus.names.concat(focus.norm(text.split("\n")))
                probe.running = true
            }
        }
    }
    Process {
        id: probe
        command: ["sh", "-c", "[ -n \"$HYPRLAND_INSTANCE_SIGNATURE\" ] && exec hyprctl clients -j"]
        stdout: StdioCollector {
            onStreamFinished: {
                let list = []
                try { list = JSON.parse(text) } catch (e) {}          // not Hyprland: no list
                const addr = focus.pick(list, focus.names)
                const app = focus.launch
                focus.launch = null
                // the address comes from Hyprland; refuse anything that isn't 0x and hex before it goes into a command
                if (!/^0x[0-9a-f]+$/i.test(addr)) { if (app) focus.start(app); return }
                go.command = ["sh", "-c", 'hyprctl dispatch "hl.dsp.focus({ window = \\"address:$1\\" })" | grep -qi "^ok" || hyprctl dispatch focuswindow "address:$1"', "sh", addr]
                go.running = true
            }
        }
    }
    Process { id: go }
}
