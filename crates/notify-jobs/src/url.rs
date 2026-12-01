//! Paths and URLs as jobs report them: "file:///a/b%20c" -> /a/b c, shown with ~ and without passwords.

use std::path::PathBuf;

fn percent_decode(s: &str) -> String {
    notify_fs::percent_decode_str(s)
}

/// A local path from "file:///..." or a plain absolute path; None for remote URLs and non-paths.
pub fn local_path(s: &str) -> Option<PathBuf> {
    let p = if let Some(rest) = s.strip_prefix("file://") {
        percent_decode(rest.strip_prefix("localhost").unwrap_or(rest))
    } else if s.starts_with('/') {
        s.to_string()
    } else {
        return None;
    };
    let p = p.trim_end_matches("/.").to_string();
    (p.starts_with('/')).then(|| PathBuf::from(if p.len() > 1 { p.trim_end_matches('/').to_string() } else { p }))
}

pub(crate) fn tilde(p: &str) -> String {
    match std::env::var("HOME") {
        Ok(h) if !h.is_empty() && h != "/" && (p == h || p.starts_with(&format!("{h}/"))) => format!("~{}", &p[h.len()..]),
        _ => p.to_string(),
    }
}

/// A URL for display: local paths with ~, remote ones without the user name or password.
pub fn pretty_url(s: &str) -> String {
    if let Some(p) = local_path(s) {
        return tilde(&p.to_string_lossy());
    }
    match s.split_once("://") {
        Some((scheme, rest)) => {
            let (host, path) = rest.split_once('/').map(|(h, p)| (h, format!("/{p}"))).unwrap_or((rest, String::new()));
            let host = host.rsplit_once('@').map(|(_, h)| h).unwrap_or(host);
            format!("{scheme}://{host}{}", percent_decode(&path))
        }
        None => s.to_string(),
    }
}
