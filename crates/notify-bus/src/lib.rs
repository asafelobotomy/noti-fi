//! `notify serve`: runs notifd (Quickshell) on a private bus and owns `org.freedesktop.Notifications` for it on the session bus.
//!
//! Quickshell's notification server cannot be extended, and it only answers on a bus where it owns the name. So notifd's
//! Quickshell gets a bus of its own, and this program stands in front of it: every call is passed straight through, every
//! signal (ActionInvoked, NotificationClosed, ...) is passed back, and `Inhibit` (which Quickshell does not have) is answered
//! here. If Quickshell or the private bus stops, this stops too, and systemd starts the whole set again.

mod burst;
mod front;
mod private;

use std::path::Path;
use std::process::{Child, Command};
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::mpsc::{Receiver, channel};
use std::sync::{Arc, Mutex};
use std::time::{Duration, Instant};

use anyhow::{Context, Result, bail};
use zbus::MatchRule;
use zbus::blocking::{Connection, MessageIterator};
use zbus::fdo::{RequestNameFlags, RequestNameReply};
use zbus::message::Type as MessageType;

use front::Front;
pub use front::{Inhibition, Inhibitions, NAME, PATH};
use private::PrivateBus;

/// The signals apps listen for, and their argument types.
const SIGNALS: [&str; 4] = ["ActionInvoked", "NotificationClosed", "ActivationToken", "NotificationReplied"];

/// The per-user runtime folder (mode 0700). Without it there is no safe place for the private bus: a shared /tmp is not one.
fn runtime_dir() -> Result<std::path::PathBuf> {
    std::env::var_os("XDG_RUNTIME_DIR").filter(|v| !v.is_empty()).map(Into::into).context("XDG_RUNTIME_DIR is not set: no private place for notifd's bus")
}

/// Quickshell, stopped and reaped however `serve` ends (an error part-way through start-up included).
struct KillOnDrop(Child);
impl Drop for KillOnDrop {
    fn drop(&mut self) {
        let _ = self.0.kill();
        let _ = self.0.wait();
    }
}

/// Set while a helper thread runs; the supervisor stops `serve` when one ends (a dead forwarder would leave apps without
/// ActionInvoked, a dead watcher would keep inhibitions forever), and systemd starts it again.
fn running(flag: &Arc<AtomicBool>) -> Arc<AtomicBool> {
    flag.store(true, Ordering::SeqCst);
    flag.clone()
}

/// Where Qt's accessibility (screen readers) lives: asked of the session bus, since Quickshell no longer sees it.
fn a11y_address(session: &Connection) -> Option<String> {
    let r = session.call_method(Some("org.a11y.Bus"), "/org/a11y/bus", Some("org.a11y.Bus"), "GetAddress", &()).ok()?;
    r.body().deserialize::<String>().ok()
}

/// The variable that hands Quickshell the session bus's address (notifd/FocusApp.qml reads it).
pub const SESSION_ENV: &str = "NOTIFD_SESSION_BUS_ADDRESS";

/// The session bus's address, as the session gives it (systemd's default when unset).
fn session_address() -> Option<String> {
    match std::env::var("DBUS_SESSION_BUS_ADDRESS") {
        Ok(a) if !a.is_empty() => Some(a),
        _ => runtime_dir().ok().map(|d| format!("unix:path={}", d.join("bus").display())),
    }
}

/// `rules` with Qt's "Failed to register with host portal" warning turned off.
fn quiet_portal_rules(rules: Option<String>) -> String {
    let quiet = "qt.qpa.services.warning=false";
    match rules {
        Some(r) if !r.trim().is_empty() => format!("{};{quiet}", r.trim_end_matches(';')),
        _ => quiet.to_owned(),
    }
}

fn owner_on(conn: &Connection, name: &str) -> bool {
    conn.call_method(Some("org.freedesktop.DBus"), "/org/freedesktop/DBus", Some("org.freedesktop.DBus"), "NameHasOwner", &(name,))
        .ok()
        .and_then(|r| r.body().deserialize::<bool>().ok())
        .unwrap_or(false)
}

/// A question about `arg` to the session bus itself.
fn ask_bus<T: serde::de::DeserializeOwned + zbus::zvariant::Type>(conn: &Connection, method: &str, arg: &str) -> Option<T> {
    let r = conn.call_method(Some("org.freedesktop.DBus"), "/org/freedesktop/DBus", Some("org.freedesktop.DBus"), method, &(arg,)).ok()?;
    r.body().deserialize::<T>().ok()
}

/// The connection that owns the notification name.
fn owner_name(session: &Connection) -> Option<String> {
    ask_bus(session, "GetNameOwner", NAME)
}

/// The unit of uQ's bar, which shows notifications itself when noti-fi isn't there. Quickshell can't give the name back
/// while it runs.
const UQ_SHELL: &str = "uq-shell.service";

/// Whether /proc/PID/cgroup's text puts the process in uQ's bar.
fn in_uq_shell(cgroup: &str) -> bool {
    cgroup.lines().any(|l| l.split('/').any(|p| p == UQ_SHELL))
}

/// Log who shows notifications in our place, under the code whose fix gets them back.
fn say_who_owns(session: &Connection) {
    let pid: Option<u32> = ask_bus(session, "GetConnectionUnixProcessID", NAME);
    let read = |f: &str| pid.and_then(|p| std::fs::read_to_string(format!("/proc/{p}/{f}")).ok()).unwrap_or_default();
    if in_uq_shell(&read("cgroup")) {
        tracing::warn!("[NOTIFI-018] uQ's bar took over notifications while notifd wasn't running; waiting for it to let go");
        return;
    }
    let name = read("comm");
    let name = if name.trim().is_empty() { "another program" } else { name.trim() };
    tracing::warn!("[NOTIFI-019] {name} shows notifications, so notifd waits until it stops");
}

/// Pass Quickshell's signals on to the apps on the session bus, unchanged.
fn forward_signals(inner: &Connection, session: Connection, alive: Arc<AtomicBool>) -> Result<()> {
    let rule = MatchRule::builder().msg_type(MessageType::Signal).interface(NAME)?.path(PATH)?.build();
    let it = MessageIterator::for_match_rule(rule, inner, Some(64))?;
    std::thread::spawn(move || {
        let _done = Flag(alive);
        for m in it.flatten() {
            let h = m.header();
            let Some(member) = h.member().map(|m| m.to_string()) else { continue };
            if !SIGNALS.contains(&member.as_str()) {
                continue;
            }
            let body = m.body();
            let sent = match member.as_str() {
                "NotificationClosed" => body.deserialize::<(u32, u32)>().map(|b| session.emit_signal(None::<&str>, PATH, NAME, member.as_str(), &b)),
                _ => body.deserialize::<(u32, String)>().map(|b| session.emit_signal(None::<&str>, PATH, NAME, member.as_str(), &b)),
            };
            if let Ok(Err(e)) | Err(e) = sent {
                tracing::warn!("[NOTIFI-001] could not pass on {member}: {e}");
            }
        }
    });
    Ok(())
}

/// Apps that leave the bus lose their inhibitions.
fn watch_departures(session: &Connection, inh: Arc<Mutex<Inhibitions>>, changed: std::sync::mpsc::Sender<()>, alive: Arc<AtomicBool>) -> Result<()> {
    let rule = MatchRule::builder()
        .msg_type(MessageType::Signal)
        .sender("org.freedesktop.DBus")?
        .interface("org.freedesktop.DBus")?
        .member("NameOwnerChanged")?
        .build();
    let it = MessageIterator::for_match_rule(rule, session, Some(64))?;
    std::thread::spawn(move || {
        let _done = Flag(alive);
        for m in it.flatten() {
            let Ok((name, _old, new)) = m.body().deserialize::<(String, String, String)>() else { continue };
            if name.starts_with(':') && new.is_empty() && inh.lock().unwrap().drop_sender(&name) {
                tracing::info!("{name} left; its inhibition ends");
                let _ = changed.send(());
            }
        }
    });
    Ok(())
}

/// Tell notifd who inhibits (it holds popups while anyone does), and announce `Inhibited` to the session.
fn tell_notifd(rx: Receiver<()>, inh: Arc<Mutex<Inhibitions>>, session: Connection) {
    std::thread::spawn(move || {
        let mut last = None;
        while rx.recv().is_ok() {
            while rx.try_recv().is_ok() {} // coalesce bursts
            // keep trying until notifd takes the list (it may be starting or reloading); a newer change replaces it
            for attempt in 0u32.. {
                while rx.try_recv().is_ok() {}
                let list = inh.lock().unwrap().list();
                match notify_client::Client::connect_default().and_then(|mut c| c.call_raw("inhibit", serde_json::json!({ "by": list }))) {
                    Ok(_) => break,
                    Err(e) => {
                        if attempt == 20 {
                            tracing::warn!("[NOTIFI-002] notifd does not take the inhibitions yet ({e}); still trying");
                        }
                        std::thread::sleep(Duration::from_millis(if attempt < 20 { 250 } else { 1000 }));
                    }
                }
            }
            let now = !inh.lock().unwrap().by_cookie.is_empty();
            if last != Some(now) {
                last = Some(now);
                if let Ok(iface) = session.object_server().interface::<_, Front>(PATH) {
                    let emitter = iface.signal_emitter().clone();
                    let _ = zbus::block_on(iface.get().inhibited_changed(&emitter));
                }
            }
        }
    });
}

/// Clears its flag when the thread that holds it ends, however it ends.
struct Flag(Arc<AtomicBool>);
impl Drop for Flag {
    fn drop(&mut self) {
        self.0.store(false, Ordering::SeqCst);
    }
}

/// The error `serve` stops with when Quickshell stopped because the compositor went away (logout, shutdown):
/// the session is over, nothing failed. The caller exits with [`SessionEnded::EXIT`], which the unit neither
/// restarts nor counts as a failure.
#[derive(Debug)]
pub struct SessionEnded;

impl SessionEnded {
    pub const EXIT: u8 = 3;
}

impl std::fmt::Display for SessionEnded {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.write_str("the compositor went away (the session ended), so Quickshell stopped")
    }
}

impl std::error::Error for SessionEnded {}

/// Whether the Wayland compositor named by `wayland` (WAYLAND_DISPLAY: a name in `runtime`, or a path) still
/// takes connections. After logout the variable and often the socket file outlive the compositor.
pub fn compositor_alive(wayland: Option<&str>, runtime: &Path) -> bool {
    let Some(name) = wayland.filter(|w| !w.is_empty()) else {
        // no Wayland at all (X11, tests): nothing to tell
        return true;
    };
    std::os::unix::net::UnixStream::connect(runtime.join(name)).is_ok()
}

fn alive(c: &mut Child) -> bool {
    matches!(c.try_wait(), Ok(None))
}

/// Run notifd from `payload` with Quickshell at `qs`, until either stops.
pub fn serve(payload: &Path, qs: &Path) -> Result<()> {
    let runtime = runtime_dir()?;
    PrivateBus::sweep(&runtime);
    // a second notifd would take over the control socket's path (Quickshell deletes the file in its way) and leave the
    // running one unreachable: refuse while one answers there
    if notify_client::Client::connect_default().and_then(|mut c| c.ping()).is_ok() {
        bail!("notifd is already running (its control socket at {} answers); stop it first", notify_client::default_socket_path().display());
    }
    let session = Connection::session().context("connecting to the session bus")?;
    let bus = PrivateBus::start(&runtime)?;
    let inner = zbus::blocking::connection::Builder::address(bus.address.as_str())?.build().context("connecting to the private bus")?;

    let mut cmd = Command::new(qs);
    cmd.arg("-p").arg(payload).env("DBUS_SESSION_BUS_ADDRESS", &bus.address).env("NOTIFD_BEHIND_PROXY", "1");
    // the daemon runs helpers from this same `notify` (`notify share-watch`), not whichever one is first on PATH
    if let Ok(me) = std::env::current_exe() {
        cmd.env("NOTIFI_BIN", me);
    }
    if let Some(a) = a11y_address(&session) {
        cmd.env("AT_SPI_BUS_ADDRESS", a);
    }
    // Apps that notifd starts (View on a notification of an app with no window) go on the real session bus, not
    // Quickshell's private one: there they would find no tray, no portal and none of their own services.
    if let Some(a) = session_address() {
        cmd.env(SESSION_ENV, a);
    }
    // Qt registers every app with the desktop portal at start; on the private bus there is none, by design.
    // The session's own rules go along too, for the apps notifd starts.
    let rules = std::env::var("QT_LOGGING_RULES").ok();
    if let Some(r) = &rules {
        cmd.env("NOTIFD_SESSION_QT_LOGGING_RULES", r);
    }
    cmd.env("QT_LOGGING_RULES", quiet_portal_rules(rules));
    let mut qs = KillOnDrop(cmd.spawn().with_context(|| format!("starting {}", qs.display()))?);
    let qs_child = &mut qs.0;
    let deadline = Instant::now() + Duration::from_secs(20);
    while !owner_on(&inner, NAME) {
        if !alive(qs_child) {
            bail!("Quickshell exited before it took the notification name on the private bus");
        }
        if Instant::now() > deadline {
            bail!("Quickshell did not take the notification name on the private bus within 20 s");
        }
        std::thread::sleep(Duration::from_millis(100));
    }

    let inh = Arc::new(Mutex::new(Inhibitions::default()));
    let (changed, rx) = channel();
    session.object_server().at(PATH, Front { inner: inner.clone(), inhibitions: inh.clone(), changed: changed.clone(), recent: Default::default() })?;
    let (forwarding, watching) = (Arc::new(AtomicBool::new(false)), Arc::new(AtomicBool::new(false)));
    forward_signals(&inner, session.clone(), running(&forwarding))?;
    watch_departures(&session, inh.clone(), changed.clone(), running(&watching))?;
    tell_notifd(rx, inh, session.clone());
    // queue if someone (Plasma) holds the name, and do not let it be taken from us (no AllowReplacement), as the job bridge does
    let reply = session.request_name_with_flags(NAME, RequestNameFlags::ReplaceExisting.into()).context("requesting org.freedesktop.Notifications")?;
    tracing::info!("{NAME}: {reply:?} (Quickshell runs on a private bus behind it)");
    // In the queue the name comes to us as soon as its owner lets go, so wait there and say who has it. Failing instead
    // had systemd start this five times and give up, with nobody left to take over.
    let mut waiting = reply == RequestNameReply::InQueue;
    if waiting {
        say_who_owns(&session);
    }
    if let Err(e) = notify_diag::sd_ready() {
        tracing::warn!("[NOTIFI-006] could not tell systemd it is ready: {e}");
    }
    let _ = changed.send(()); // start notifd with an empty list (a restart forgets earlier inhibitions, as their apps' cookies are gone too)

    let mut bus = bus;
    loop {
        if waiting && owner_name(&session).is_some_and(|o| session.unique_name().is_some_and(|me| me.as_str() == o)) {
            waiting = false;
            tracing::info!("{NAME}: ours now, notifications show through notifd again");
        }
        if !alive(qs_child) {
            let wayland = std::env::var("WAYLAND_DISPLAY").ok();
            if !compositor_alive(wayland.as_deref(), &runtime_dir()?) {
                return Err(SessionEnded.into());
            }
            bail!("Quickshell stopped");
        }
        if !alive(&mut bus.child) {
            bail!("the private bus stopped");
        }
        if !forwarding.load(Ordering::SeqCst) || !watching.load(Ordering::SeqCst) {
            bail!("a helper thread stopped (signals or departures are no longer followed)");
        }
        std::thread::sleep(Duration::from_millis(300));
    }
}

#[cfg(test)]
mod session_tests {
    use super::{compositor_alive, in_uq_shell, quiet_portal_rules};

    #[test]
    fn uqs_bar_is_told_apart_by_its_unit() {
        assert!(in_uq_shell("0::/user.slice/user-1000.slice/user@1000.service/session.slice/uq-shell.service\n"));
        assert!(!in_uq_shell("0::/user.slice/user-1000.slice/user@1000.service/app.slice/my-uq-shell.service.d\n"));
        assert!(!in_uq_shell(""));
    }

    #[test]
    fn the_portal_warning_is_added_to_rules_already_set() {
        assert_eq!(quiet_portal_rules(None), "qt.qpa.services.warning=false");
        assert_eq!(quiet_portal_rules(Some(" ".into())), "qt.qpa.services.warning=false");
        assert_eq!(quiet_portal_rules(Some("qt.qml=true;".into())), "qt.qml=true;qt.qpa.services.warning=false");
    }

    #[test]
    fn a_compositor_that_went_away_is_told_apart() {
        let dir = std::env::temp_dir().join(format!("notifi-wl-{}", std::process::id()));
        std::fs::create_dir_all(&dir).unwrap();
        // no WAYLAND_DISPLAY: nothing to tell, so not the session ending
        assert!(compositor_alive(None, &dir));
        assert!(compositor_alive(Some(""), &dir));
        // the variable outlives the compositor: no socket, or a socket file nobody listens on
        assert!(!compositor_alive(Some("wayland-1"), &dir));
        let listener = std::os::unix::net::UnixListener::bind(dir.join("wayland-1")).unwrap();
        assert!(compositor_alive(Some("wayland-1"), &dir));
        assert!(compositor_alive(Some(dir.join("wayland-1").to_str().unwrap()), std::path::Path::new("/nowhere")));
        drop(listener);
        assert!(!compositor_alive(Some("wayland-1"), &dir));
        let _ = std::fs::remove_dir_all(&dir);
    }
}
