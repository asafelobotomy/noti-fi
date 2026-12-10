//! `notify upgrade`: look for a newer release on GitHub and, with `--apply`, install it.
//! Nothing is contacted unless you run this. The plan is shown first (and is all that happens without `--apply`).

use std::fs;
use std::path::PathBuf;
use std::process::Command;

use anyhow::{Context, Result, anyhow, bail};
use notify_update::{CURRENT, Curl, Release, install_prefix, is_newer};
use serde_json::json;

use crate::ctx::Ctx;
use crate::out::{INFO, OK, Step, run_plan, slot};
use crate::paths::paths;

/// What a copy the package manager owns is told: uQ's one rule, the same words in every app.
const PACKAGED: &str = "It arrives with your system updates: run bindleup, or your AUR helper.";

/// The package that owns this program (`pacman -Qqo`), if one does. Such a copy never replaces
/// itself: that would put files under pacman that pacman doesn't know.
fn owning_package(exe: &std::path::Path) -> Option<String> {
    let out = Command::new("pacman").arg("-Qqo").arg(exe).env("LC_ALL", "C").output().ok()?;
    let name = String::from_utf8_lossy(&out.stdout).trim().to_string();
    (out.status.success() && !name.is_empty()).then_some(name)
}

fn this_exe() -> Result<PathBuf> {
    let exe = std::env::current_exe().context("cannot tell where this program is")?;
    Ok(fs::canonicalize(&exe).unwrap_or(exe))
}

/// Where this program is installed, as a folder the user can write to.
fn writable_prefix() -> Result<PathBuf> {
    let exe = this_exe()?;
    if let Some(pkg) = owning_package(&exe) {
        bail!("this noti-fi is the {pkg} package, so it doesn't update itself. {PACKAGED}");
    }
    let prefix = install_prefix(&exe).ok_or_else(|| anyhow!("{} is not in a `bin` folder, so it looks like a build rather than an installed copy. Install from a release archive first (see the README), then run this from there.", exe.display()))?;
    let probe = prefix.join("bin").join(".notify-upgrade-probe");
    fs::write(&probe, b"")
        .map_err(|e| anyhow!("cannot write to {} ({e}). A system-wide copy updates with your package tool: {PACKAGED}", prefix.join("bin").display()))?;
    let _ = fs::remove_file(&probe);
    Ok(prefix)
}

fn describe(r: &Release) -> String {
    format!("noti-fi {} is available (you have {CURRENT}): {}", r.version, r.page)
}

/// `upgrade --plan --json`: what `--apply` would do, as one plan document, and whether it would refuse (a package install,
/// a folder it cannot write to). Nothing is downloaded or changed.
fn plan(ctx: &Ctx) -> Result<()> {
    let rel = notify_update::latest(&Curl).map_err(|e| anyhow!("could not check for updates: {e}"))?;
    let refusal = match (is_newer(CURRENT, &rel.version), writable_prefix()) {
        (false, _) => Some(format!("noti-fi {CURRENT} is already the latest release.")),
        (true, Err(e)) => Some(format!("{e}")),
        (true, Ok(_)) => None,
    };
    let prefix = writable_prefix().map(|p| p.display().to_string()).unwrap_or_default();
    let change = |label: String, detail: String| json!({ "group": "Update", "label": label, "detail": detail, "reversible": false });
    let mut changes = vec![
        change(format!("Download {}", rel.archive_name), "its checksum is checked before anything is replaced".into()),
        change("Replace notify, notify-panel and the launcher".into(), prefix),
    ];
    if paths().takeover_state.exists() {
        changes.push(change("Refresh the daemon".into(), "notifications pause for about a second".into()));
    }
    let doc = json!({ "summary": format!("Update noti-fi {CURRENT} to {}", rel.version), "changes": changes, "would_refuse": refusal.is_some(), "reason": refusal.unwrap_or_default() });
    ctx.out.document(&doc);
    Ok(())
}

pub fn upgrade(ctx: &Ctx, apply: bool, plan_only: bool) -> Result<()> {
    if plan_only {
        return plan(ctx);
    }
    let out = ctx.out;
    // fail early, before any network use, when this copy cannot be replaced
    let prefix = if apply { Some(writable_prefix()?) } else { None };

    let rel = notify_update::latest(&Curl).map_err(|e| anyhow!("could not check for updates: {e}"))?;
    let newer = is_newer(CURRENT, &rel.version);
    if !newer {
        if out.json && !apply {
            out.document(&json!({"current": CURRENT, "latest": rel.version, "newer": false, "page": rel.page}));
        } else if out.json {
            out.result(true, "already up to date");
        } else {
            out.line(OK, &format!("noti-fi {CURRENT} is up to date (the latest release is {})", rel.version), None);
        }
        return Ok(());
    }
    if !apply {
        if out.json {
            out.document(&json!({"current": CURRENT, "latest": rel.version, "newer": true, "page": rel.page, "notes": rel.notes}));
        } else {
            out.line(INFO, &describe(&rel), None);
            if this_exe().ok().and_then(|e| owning_package(&e)).is_some() {
                out.text(&format!("  {PACKAGED}"));
                return Ok(());
            }
            out.text("  `notify upgrade --apply` will: download it, check its checksum, replace notify and notify-panel here, then refresh the daemon");
            out.text("  (notifications pause for about a second). Restart the panel afterwards to use the new version.");
        }
        return Ok(());
    }

    let prefix = prefix.expect("checked above");
    let bytes = slot(Vec::<u8>::new());
    let skipped = slot(None::<String>);
    let skipped2 = skipped.clone();
    let (b1, b2) = (bytes.clone(), bytes.clone());
    let (rel1, rel2) = (rel.clone(), rel.clone());
    let new_notify = prefix.join("bin/notify");
    let daemon_installed = paths().takeover_state.exists();
    let json_mode = out.json;
    let mut steps = vec![
        Step::new(format!("download {} and check its checksum", rel.archive_name), move || {
            *b1.borrow_mut() = notify_update::download_verified(&Curl, &rel1).map_err(|e| anyhow!(e))?;
            Ok(())
        }),
        Step::new(format!("replace notify, notify-panel and the launcher in {}", prefix.display()), {
            let prefix = prefix.clone();
            move || {
                let work = crate::sys::private_dir("notify-upgrade")?;
                let r = notify_update::install_archive(&b2.borrow(), &rel2.version, &prefix, &work, notify_update::host_qt_version().as_deref())
                    .map_err(|e| anyhow!(e));
                let _ = fs::remove_dir_all(&work);
                *skipped2.borrow_mut() = r?.panel_skipped;
                Ok(())
            }
        }),
    ];
    if daemon_installed {
        steps.push(Step::new("refresh the daemon with the new version (notify update)", move || {
            let mut c = Command::new(&new_notify);
            c.arg("update");
            if json_mode {
                c.arg("--json");
            }
            let st = c.status().context("running the new notify update")?;
            if st.success() { Ok(()) } else { bail!("the new version was installed, but refreshing the daemon failed; run `notify update` to see why") }
        }));
    } else {
        steps.push(Step::note("(the daemon is not installed on this machine, so there is nothing to refresh)"));
    }
    out.line(INFO, &describe(&rel), None);
    run_plan(&out, "upgrade", steps, false)?;
    match skipped.borrow().as_deref() {
        None => out.result(true, &format!("updated to noti-fi {}. Restart the panel (noti-fi) to use it.", rel.version)),
        Some(why) => out.result(true, &format!("updated notify to {}, but notify-panel was NOT replaced: {why}. Build the panel for this machine with `makepkg -si` (packaging/PKGBUILD) or `cargo build --release -p notify-panel`.", rel.version)),
    }
    Ok(())
}
