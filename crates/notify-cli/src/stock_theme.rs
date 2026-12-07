//! The six theme colours the rules.json that `notify takeover` wrote up to noti-fi 0.18.1 set. They are the daemon's own
//! defaults, but a colour in rules.json wins over a desktop's design tokens (theme.tokens), and takeover keeps an existing
//! rules.json, so on those installs notifd never showed uQ's theme (uQ's live check N7). `notify serve` removes them.

use std::fs;
use std::path::Path;

use anyhow::{Result, bail};
use notify_panel_core::draft::{SaveOutcome, save};
use serde_json::Value;

pub const STOCK_COLOURS: [(&str, &str); 6] =
    [("card", "#1d1f27"), ("border", "#2c2f3a"), ("text", "#f2f3f7"), ("subtext", "#b9bccb"), ("button", "#272a36"), ("buttonHover", "#323646")];

/// Remove from `text`'s theme every colour that is still its stock value, so the desktop's tokens show through. Without
/// tokens nothing looks different: the daemon's defaults are the same colours. Returns the new text and the keys removed,
/// or None when there is nothing to remove (or the text isn't a JSON object, which the daemon reports itself).
pub fn without_stock_colours(text: &str) -> Option<(String, Vec<&'static str>)> {
    let mut v: Value = serde_json::from_str(text).ok()?;
    let theme = v.get_mut("theme")?.as_object_mut()?;
    let removed: Vec<&'static str> = STOCK_COLOURS
        .iter()
        .filter(|(k, stock)| theme.get(*k).and_then(Value::as_str).is_some_and(|c| c.eq_ignore_ascii_case(stock)))
        .map(|(k, _)| *k)
        .collect();
    if removed.is_empty() {
        return None;
    }
    for k in &removed {
        theme.remove(*k);
    }
    Some((serde_json::to_string_pretty(&v).ok()? + "\n", removed))
}

/// Drop the stock colours from the rules.json at `path`, if it has any (the old file is kept as `rules.json.bak`).
pub fn migrate(path: &Path) -> Result<Vec<&'static str>> {
    let Ok(old) = fs::read_to_string(path) else { return Ok(Vec::new()) };
    let Some((new, removed)) = without_stock_colours(&old) else { return Ok(Vec::new()) };
    match save(path, &new, &old, false) {
        SaveOutcome::Saved => Ok(removed),
        SaveOutcome::Conflict { .. } => bail!("{} changed while it was read; left as it is", path.display()),
        SaveOutcome::Failed(e) => bail!("{e}"),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const OLD_TAKEOVER: &str = r##"{
  "screen": "",
  "theme": {
    "card": "#1d1f27",
    "border": "#2c2f3a",
    "text": "#f2f3f7",
    "subtext": "#b9bccb",
    "button": "#272a36",
    "buttonHover": "#323646",
    "timerStyle": "line"
  },
  "rules": []
}
"##;

    #[test]
    fn the_old_takeover_file_loses_its_six_colours_and_keeps_the_rest() {
        let (new, removed) = without_stock_colours(OLD_TAKEOVER).unwrap();
        assert_eq!(removed, ["card", "border", "text", "subtext", "button", "buttonHover"]);
        let v: Value = serde_json::from_str(&new).unwrap();
        assert_eq!(v["theme"], serde_json::json!({"timerStyle": "line"}));
        assert_eq!(v["screen"], "");
        assert!(new.find("\"screen\"").unwrap() < new.find("\"theme\"").unwrap(), "the keys keep their order");
    }

    #[test]
    fn the_shipped_rules_json_has_none_of_them() {
        assert!(without_stock_colours(crate::payload::DEFAULT_RULES).is_none());
    }

    #[test]
    fn a_colour_someone_chose_is_kept() {
        let text = OLD_TAKEOVER.replace("\"#1d1f27\"", "\"#000000\"").replace("\"#323646\"", "\"#ABCDEF\"");
        let (new, removed) = without_stock_colours(&text).unwrap();
        assert_eq!(removed, ["border", "text", "subtext", "button"]);
        let v: Value = serde_json::from_str(&new).unwrap();
        assert_eq!(v["theme"]["card"], "#000000");
        assert_eq!(v["theme"]["buttonHover"], "#ABCDEF");
    }

    #[test]
    fn nothing_to_do_leaves_the_text_alone() {
        assert!(without_stock_colours(r##"{"theme": {"card": "#101010"}}"##).is_none());
        assert!(without_stock_colours(r#"{"rules": []}"#).is_none());
        assert!(without_stock_colours(r#"{"theme": "dark"}"#).is_none());
        assert!(without_stock_colours("not json").is_none());
        assert!(without_stock_colours(r#"{"theme": {"card": 3}}"#).is_none());
    }

    #[test]
    fn migrate_rewrites_the_real_file_behind_a_link_and_keeps_a_backup() {
        let tmp = std::env::temp_dir().join(format!("notify-stock-theme-test-{}", std::process::id()));
        let _ = fs::remove_dir_all(&tmp);
        fs::create_dir_all(tmp.join("config")).unwrap();
        let (real, link) = (tmp.join("config/rules.json"), tmp.join("rules.json"));
        fs::write(&real, OLD_TAKEOVER).unwrap();
        std::os::unix::fs::symlink(&real, &link).unwrap();

        assert_eq!(migrate(&link).unwrap().len(), 6);
        assert!(fs::symlink_metadata(&link).unwrap().file_type().is_symlink());
        let v: Value = serde_json::from_str(&fs::read_to_string(&real).unwrap()).unwrap();
        assert!(v["theme"].get("card").is_none());
        assert_eq!(fs::read_to_string(tmp.join("config/rules.json.bak")).unwrap(), OLD_TAKEOVER);

        assert!(migrate(&link).unwrap().is_empty(), "a second start changes nothing");
        assert!(migrate(&tmp.join("missing.json")).unwrap().is_empty());
        let _ = fs::remove_dir_all(&tmp);
    }
}
