//! The release archive downloads through Hauler, uQ's download manager, when it has `hauler curl`
//! (0.3.0+). `hauler curl` hands a plain download to Hauler, shown in its list as from noti-fi, and
//! runs the real curl with the same options for anything Hauler doesn't take (hand-off off), so the
//! download works either way.

use std::path::Path;
use std::process::Command;
use std::sync::OnceLock;

use super::CURRENT;

/// The release archive is a few MB; never hold more in memory.
const MAX_BYTES: u64 = 300_000_000;

/// `hauler` when it has `hauler curl`: `NOTI_FI_HAULER` names it (empty: never), else `hauler`.
pub(crate) fn program() -> Option<String> {
    static FOUND: OnceLock<Option<String>> = OnceLock::new();
    FOUND
        .get_or_init(|| {
            let name = match std::env::var("NOTI_FI_HAULER") {
                Ok(p) if p.is_empty() => return None,
                Ok(p) => p,
                Err(_) => "hauler".into(),
            };
            takes_curl(&name).then_some(name)
        })
        .clone()
}

/// `hauler curl --version` runs the real curl's --version, so only a Hauler with `curl` succeeds.
fn takes_curl(program: &str) -> bool {
    Command::new(program)
        .args(["curl", "--version"])
        .stdout(std::process::Stdio::null())
        .stderr(std::process::Stdio::null())
        .status()
        .is_ok_and(|s| s.success())
}

/// Download `url` (HTTPS only, redirects too) through `hauler curl` into a private file, and read it.
pub(crate) fn get(program: &str, url: &str, limit: &str) -> Result<Vec<u8>, String> {
    let dir = Folder::new()?;
    let file = dir.0.join("release.tar.gz");
    let out = command(program, url, limit, &file).output().map_err(|e| format!("cannot run hauler: {e}"))?;
    if !out.status.success() {
        return Err(format!("download failed: {}", String::from_utf8_lossy(&out.stderr).trim()));
    }
    let size = std::fs::metadata(&file).map_err(|e| format!("download failed: {e}"))?.len();
    if size > MAX_BYTES {
        return Err(format!("download failed: {size} bytes is more than a release archive"));
    }
    std::fs::read(&file).map_err(|e| format!("download failed: {e}"))
}

/// A private folder (0700) for the download, removed when dropped.
struct Folder(std::path::PathBuf);

impl Folder {
    fn new() -> Result<Self, String> {
        use std::os::unix::fs::DirBuilderExt;
        let nanos = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.subsec_nanos()).unwrap_or(0);
        let path = std::env::temp_dir().join(format!("noti-fi-update-{}-{nanos}", std::process::id()));
        std::fs::DirBuilder::new().mode(0o700).create(&path).map_err(|e| format!("cannot make a download folder: {e}"))?;
        Ok(Self(path))
    }
}

impl Drop for Folder {
    fn drop(&mut self) {
        let _ = std::fs::remove_dir_all(&self.0);
    }
}

/// Only options `hauler curl` hands to Hauler, so the hand-off isn't skipped for an unknown one.
fn command(program: &str, url: &str, limit: &str, file: &Path) -> Command {
    let mut cmd = Command::new(program);
    cmd.args(["curl", "--hauler-from", "noti-fi"])
        .args(["--fail", "--silent", "--show-error", "--location", "--proto", "=https", "--proto-redir", "=https", "--max-time", limit])
        .args(["--user-agent", &format!("noti-fi/{CURRENT}")])
        .arg("--output")
        .arg(file)
        .args(["--url", url]);
    cmd
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Write a script to run. A child process writes it, so this one never holds it open for
    /// writing: another test thread's fork would inherit that descriptor, and running the script
    /// meanwhile fails with ETXTBSY ("Text file busy").
    fn write_script(path: &Path, body: &str) {
        use std::io::Write;
        let mut child =
            Command::new("/bin/sh").args(["-c", "cat > \"$1\" && chmod 755 \"$1\"", "sh"]).arg(path).stdin(std::process::Stdio::piped()).spawn().unwrap();
        let mut stdin = child.stdin.take().unwrap();
        stdin.write_all(body.as_bytes()).unwrap();
        drop(stdin);
        assert!(child.wait().unwrap().success());
    }

    #[test]
    fn hands_the_archive_to_hauler_curl() {
        let dir = Folder::new().unwrap();
        let fake = dir.0.join("hauler");
        let args = dir.0.join("args");
        // Saves its arguments and writes "archive" to the --output file.
        let script = format!(
            "#!/bin/sh\nprintf '%s\\n' \"$@\" > '{}'\nwhile [ $# -gt 0 ]; do [ \"$1\" = --output ] && printf archive > \"$2\"; shift; done\n",
            args.display()
        );
        write_script(&fake, &script);
        let fake = fake.to_str().unwrap();
        assert!(takes_curl(fake));
        assert_eq!(get(fake, "https://github.com/x.tar.gz", "300").unwrap(), b"archive");
        let args = std::fs::read_to_string(args).unwrap();
        let args: Vec<&str> = args.lines().collect();
        assert_eq!(args[..3], ["curl", "--hauler-from", "noti-fi"]);
        assert!(args.contains(&"=https"));
        assert_eq!(args[args.len() - 2..], ["--url", "https://github.com/x.tar.gz"]);
        assert!(!takes_curl("/definitely/not/hauler"));
        assert!(!takes_curl("false"));
    }
}
