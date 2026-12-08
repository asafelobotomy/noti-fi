//! Portal notification routing: which backend serves `org.freedesktop.impl.portal.Notification`, and the
//! user routing file notify writes to send it to the GTK backend (which forwards to org.freedesktop.Notifications).
//! On uQ, uQ routes it itself (uqd forwards to org.freedesktop.Notifications the same way), so notify writes nothing.

use super::*;

pub const PORTAL_MARK: &str = "# managed by notify: routes portal notifications through notifd";
const NOTIFICATION: &str = "org.freedesktop.impl.portal.Notification";

fn session_desktops() -> Vec<String> {
    std::env::var("XDG_CURRENT_DESKTOP").unwrap_or_default().split(':').filter(|d| !d.is_empty()).map(str::to_lowercase).collect()
}

fn env_dirs(var: &str, default: &str) -> Vec<PathBuf> {
    let v = std::env::var(var).ok().filter(|v| !v.is_empty()).unwrap_or_else(|| default.into());
    v.split(':').filter(|d| !d.is_empty()).map(PathBuf::from).collect()
}

/// Where the backends' `.portal` files are; XDG_DESKTOP_PORTAL_DIR moves it, as it does for xdg-desktop-portal.
fn portals_dir() -> PathBuf {
    std::env::var_os("XDG_DESKTOP_PORTAL_DIR").filter(|v| !v.is_empty()).map(PathBuf::from).unwrap_or_else(|| "/usr/share/xdg-desktop-portal/portals".into())
}

/// Folders xdg-desktop-portal reads routing files from, first match wins.
fn conf_dirs() -> Vec<PathBuf> {
    let mut dirs = vec![crate::paths::xdg("XDG_CONFIG_HOME", ".config")];
    dirs.extend(env_dirs("XDG_CONFIG_DIRS", "/etc/xdg"));
    dirs.push("/etc".into());
    dirs.push(crate::paths::xdg("XDG_DATA_HOME", ".local/share"));
    dirs.extend(env_dirs("XDG_DATA_DIRS", "/usr/local/share:/usr/share"));
    dirs.into_iter().map(|d| d.join("xdg-desktop-portal")).collect()
}

/// The routing file this session's xdg-desktop-portal reads: per folder, `<desktop>-portals.conf` for each
/// desktop in XDG_CURRENT_DESKTOP, then `portals.conf`.
fn routing_file() -> Option<PathBuf> {
    let mut names: Vec<String> = session_desktops().iter().map(|d| format!("{d}-portals.conf")).collect();
    names.push("portals.conf".into());
    conf_dirs().into_iter().flat_map(|d| names.iter().map(move |n| d.join(n)).collect::<Vec<_>>()).find(|f| f.is_file())
}

/// A `.portal` file's `Interfaces=` list.
fn interfaces(portal: &Path) -> Vec<String> {
    let text = fs::read_to_string(portal).unwrap_or_default();
    text.lines().filter_map(|l| l.strip_prefix("Interfaces=")).flat_map(|v| v.split(';')).map(|s| s.trim().to_string()).collect()
}

fn implements_notification(backend: &str) -> bool {
    interfaces(&portals_dir().join(format!("{backend}.portal"))).iter().any(|i| i == NOTIFICATION)
}

/// The backend list routing gives Notification: its own key, else `default`.
fn notification_route(conf: &str) -> Option<String> {
    let (mut own, mut default, mut preferred) = (None, None, false);
    for line in conf.lines().map(str::trim) {
        if line.starts_with('[') {
            preferred = line == "[preferred]";
        } else if preferred && let Some((k, v)) = line.split_once('=') {
            match k.trim() {
                NOTIFICATION => own = Some(v.trim().to_string()),
                "default" => default = Some(v.trim().to_string()),
                _ => {}
            }
        }
    }
    own.or(default)
}

/// The backend serving Notification in this session, if any.
pub fn notification_backend() -> Option<String> {
    let route = routing_file().and_then(|f| fs::read_to_string(f).ok()).and_then(|t| notification_route(&t)).unwrap_or_else(|| "*".into());
    for name in route.split(';').map(str::trim).filter(|n| !n.is_empty()) {
        match name {
            "none" => return None,
            "*" => {
                let mut all: Vec<PathBuf> = fs::read_dir(portals_dir()).into_iter().flatten().flatten().map(|e| e.path()).collect();
                all.sort();
                let any = all.iter().filter(|p| p.extension().is_some_and(|e| e == "portal")).find(|p| interfaces(p).iter().any(|i| i == NOTIFICATION));
                if let Some(stem) = any.and_then(|p| p.file_stem()) {
                    return Some(stem.to_string_lossy().into_owned());
                }
            }
            n if implements_notification(n) => return Some(n.to_string()),
            _ => {}
        }
    }
    None
}

/// Whether notifications from `backend` reach org.freedesktop.Notifications (notifd, once it owns that name).
pub fn reaches_notifd(backend: Option<&str>) -> bool {
    matches!(backend, Some("uqd" | "gtk"))
}

pub fn describe_backend(backend: Option<&str>) -> String {
    match backend {
        Some("uqd") => "uqd (uQ's portal; forwards to org.freedesktop.Notifications)".into(),
        Some("gtk") => "gtk (xdg-desktop-portal-gtk; sends through org.freedesktop.Notifications)".into(),
        Some(b) => format!("{b} (shows them itself, not through notifd)"),
        None => "nothing (portal notifications are dropped)".into(),
    }
}

fn notify_made(f: &Path) -> bool {
    fs::read_to_string(f).is_ok_and(|t| t.contains(PORTAL_MARK))
}

/// uQ routes portals itself: a uQ session with uQ's routing file installed, or uqd serving Notification.
/// notify then writes no routing file, since one of its own would hide uQ's.
pub fn uq_routes() -> bool {
    session_desktops().iter().any(|d| d == "uq")
        && (conf_dirs().iter().map(|d| d.join("uq-portals.conf")).any(|f| f.is_file() && !notify_made(&f)) || implements_notification("uqd"))
}

fn served_line() -> String {
    format!("  Notification is served by {}", describe_backend(notification_backend().as_deref()))
}

pub fn portal_enable(ctx: &Ctx) -> Result<bool> {
    let p = paths();
    if uq_routes() {
        if notify_made(&p.portal) {
            fs::remove_file(&p.portal)?;
            systemctl(ctx, &["restart", "xdg-desktop-portal.service"]);
            ctx.out.text(&format!("  removed {} (notify's routing there would hide uQ's)", p.portal.display()));
        }
        ctx.out.text(&format!("  uQ routes portal notifications itself; nothing to write.\n{}", served_line()));
        return Ok(false);
    }
    if p.portal.exists() && !notify_made(&p.portal) {
        ctx.out.text(&format!("  ! {} already exists and was not made by notify; leaving it alone", p.portal.display()));
        return Ok(false);
    }
    if !portals_dir().join("gtk.portal").exists() {
        ctx.out.text("  ! xdg-desktop-portal-gtk is not installed (it provides the notification route notifd needs)");
        return Ok(false);
    }
    let mut base = fs::read_to_string(&p.portal_system).unwrap_or_else(|_| "[preferred]\ndefault=*\n".to_string());
    let key = format!("{NOTIFICATION}=");
    if base.lines().any(|l| l.starts_with(&key)) {
        base = base.lines().map(|l| if l.starts_with(&key) { format!("{key}gtk") } else { l.to_string() }).collect::<Vec<_>>().join("\n") + "\n";
    } else {
        base = base.trim_end_matches('\n').to_string() + &format!("\n{key}gtk\n");
    }
    atomic_write(&p.portal, &format!("{PORTAL_MARK}\n{base}"))?;
    systemctl(ctx, &["restart", "xdg-desktop-portal.service"]);
    Ok(true)
}

pub fn portal_disable(ctx: &Ctx) -> Result<bool> {
    let p = paths();
    if notify_made(&p.portal) {
        fs::remove_file(&p.portal)?;
        systemctl(ctx, &["restart", "xdg-desktop-portal.service"]);
        return Ok(true);
    }
    Ok(false)
}

pub fn portal(ctx: &Ctx, remove: bool, dry: bool) -> Result<()> {
    let p = paths();
    let title = format!("{}{} portal routing", if dry { "DRY RUN - " } else { "" }, if remove { "remove" } else { "enable" });
    ctx.out.text(&title);
    let dry_done = "\nDry run only; nothing was changed.";
    if remove {
        ctx.out.text(&format!(
            "  remove {} (if made by notify) and restart xdg-desktop-portal; Flatpak notifications go back to the desktop's own route",
            p.portal.display()
        ));
        let done = !dry && portal_disable(ctx)?;
        ctx.out.text(&served_line());
        ctx.out.result(
            true,
            if dry {
                dry_done
            } else if done {
                "  done"
            } else {
                "  nothing to remove"
            },
        );
        return Ok(());
    }
    if uq_routes() {
        ctx.out.text("  uQ routes portal notifications itself (uq-portals.conf); notify writes no routing file");
        if notify_made(&p.portal) {
            ctx.out.text(&format!("  remove {} (notify's routing there would hide uQ's)", p.portal.display()));
            if !dry {
                portal_disable(ctx)?;
            }
        }
        ctx.out.text(&served_line());
        ctx.out.result(true, if dry { dry_done } else { "nothing to change" });
        return Ok(());
    }
    ctx.out.text(&format!("  write {}: Notification backend -> gtk (the GTK backend sends through org.freedesktop.Notifications)", p.portal.display()));
    ctx.out.text("  restart xdg-desktop-portal (apps keep running; portal dialogs may blink for a second)");
    if dry {
        ctx.out.text(&served_line());
        ctx.out.result(true, dry_done);
        return Ok(());
    }
    let enabled = portal_enable(ctx)?;
    ctx.out.text(&served_line());
    if !enabled {
        bail!("portal routing was not enabled")
    }
    ctx.out.result(true, "portal routing enabled");
    Ok(())
}
