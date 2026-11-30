//! The General settings (theme, history, sound ...) as a flat list of fields.

use super::*;

impl Draft {
    /// Everything the Zones and Appearance pages show, with the daemon's defaults filled in for missing keys.
    pub fn settings_view(&self) -> Value {
        let g = |path: &str| lookup(&self.value, path).cloned();
        let mut out = Map::new();
        for (path, default) in SETTING_DEFAULTS {
            out.insert((*path).into(), g(path).unwrap_or_else(|| default_value(default)));
        }
        let mut zones = Vec::new();
        if let Some(z) = self.value.get("zones").and_then(Value::as_object) {
            for (id, v) in z {
                let used = self.rules().iter().filter(|r| r.zone == *id).count();
                zones.push(json!({
                    "id": id,
                    "label": v.get("label").and_then(Value::as_str).unwrap_or(""),
                    "anchor": v.get("anchor").and_then(Value::as_str).unwrap_or("top-right"),
                    "accent": v.get("accent").and_then(Value::as_str).unwrap_or(""),
                    "style": STYLE_KEYS.iter().filter(|k| **k != "group").map(|k| (k.to_string(), json!(outcome_text(v, k)))).collect::<Map<String, Value>>(),
                    "x": v.get("x").and_then(Value::as_f64).unwrap_or(0.5),
                    "y": v.get("y").and_then(Value::as_f64).unwrap_or(0.5),
                    "rules": used,
                }));
            }
        }
        json!({"values": out, "zones": zones})
    }

    /// Set a scalar setting by dotted path (`theme.card`, `sound.enabled`, `maxVisible`...). Only known settings are accepted.
    /// Text for a text setting; "" removes the key (the daemon then uses its default). Numbers and booleans are parsed.
    /// `zones.<id>.anchor` is where that group's popups show: one of the places a zone can be.
    pub fn set_setting(&mut self, path: &str, text: &str) -> Result<(), String> {
        if let Some(id) = zone_anchor_key(path) {
            if text.is_empty() {
                return Err("a group always has a place; choose one".into());
            }
            // the daemon's own groups are not in every file: write the one being placed (and Personal, which a file with no groups has)
            for (zone, label, anchor, named) in self.group_places() {
                if !named && (zone == id || zone == "personal") && ANCHORS.contains(&text) {
                    let accent = if zone == "system" { "#fbbf24" } else { "#60a5fa" };
                    self.zones_mut().insert(zone, json!({"anchor": anchor, "accent": accent, "label": label}));
                }
            }
            return self.set_zone_field(id, "anchor", text);
        }
        let Some((_, kind)) = SETTING_DEFAULTS.iter().find(|(p, _)| *p == path) else { return Err(format!("unknown setting '{path}'")) };
        let value = match *kind {
            Kind::Text(_) | Kind::Color(_) => {
                if text.is_empty() {
                    None
                } else {
                    Some(json!(text))
                }
            }
            Kind::Bool(_) => match text {
                "true" => Some(json!(true)),
                "false" => Some(json!(false)),
                "" => None,
                _ => return Err(format!("'{text}' is not true or false")),
            },
            Kind::Num(_) => {
                let t = text.trim();
                if t.is_empty() {
                    None
                } else {
                    let n: f64 = t.parse().map_err(|_| format!("'{t}' is not a number"))?;
                    if n < 0.0 || !n.is_finite() {
                        return Err("must be zero or more".into());
                    }
                    Some(if n.fract() == 0.0 { json!(n as i64) } else { json!(n) })
                }
            }
        };
        let parts: Vec<&str> = path.split('.').collect();
        let mut cur = self.value.as_object_mut().expect("draft is an object");
        for k in &parts[..parts.len() - 1] {
            let e = cur.entry(*k).or_insert_with(|| json!({}));
            if !e.is_object() {
                *e = json!({});
            }
            cur = e.as_object_mut().unwrap();
        }
        let last = parts[parts.len() - 1];
        match value {
            Some(v) => cur.insert(last.into(), v),
            None => cur.remove(last),
        };
        Ok(())
    }
}

/// One setting `notify config` can read and change: its key, its type (`text`, `color`, `bool`, `number`), the daemon's default,
/// and, for a few text settings, the only values that make sense.
pub struct SettingSpec {
    pub key: &'static str,
    pub kind: &'static str,
    pub default: Value,
    pub choices: &'static [&'static str],
}

/// Every scalar setting, in the order the panel lists them.
pub fn setting_specs() -> Vec<SettingSpec> {
    SETTING_DEFAULTS
        .iter()
        .map(|(key, k)| SettingSpec {
            key,
            kind: match k {
                Kind::Text(_) => "text",
                Kind::Color(_) => "color",
                Kind::Bool(_) => "bool",
                Kind::Num(_) => "number",
            },
            default: default_value(k),
            choices: match *key {
                "center.anchor" => &ANCHORS[..9], // the list can't be `free`
                "transfer.chart" => &["bars", "line", "heatmap"],
                "theme.timerStyle" => &["none", "line", "circle", "frame"],
                "theme.popupStyle" => &["card", "pill"],
                "theme.pillExpand" => &["hover", "click"],
                "theme.density" => &["comfortable", "compact"],
                "theme.motion" => &["slide", "fade", "none"],
                _ => &[],
            },
        })
        .collect()
}

impl Draft {
    /// Where each group's popups show: (id, label, place, whether the file names the group). The daemon always has a System
    /// group, and a Personal one when the file names none; those are listed too, so their place can be chosen.
    pub fn group_places(&self) -> Vec<(String, String, String, bool)> {
        let text = |z: &Value, k: &str, or: &str| z.get(k).and_then(Value::as_str).filter(|t| !t.is_empty()).unwrap_or(or).to_string();
        let zones = self.value.get("zones").and_then(Value::as_object);
        let mut out: Vec<_> = zones.into_iter().flatten().map(|(id, z)| (id.clone(), text(z, "label", id), text(z, "anchor", "top-right"), true)).collect();
        if out.is_empty() {
            out.push(("personal".into(), "Personal".into(), "top-right".into(), false));
        }
        if !out.iter().any(|z| z.0 == "system") {
            out.push(("system".into(), "System".into(), "bottom-right".into(), false));
        }
        out
    }

    /// Whether the file sets this setting (otherwise the daemon uses its default).
    pub fn setting_is_set(&self, path: &str) -> bool {
        lookup(&self.value, path).is_some()
    }

    /// The setting's value as the daemon would use it: the file's, or the default.
    pub fn setting_value(&self, path: &str) -> Option<Value> {
        if let Some(id) = zone_anchor_key(path) {
            return self.group_places().into_iter().find(|z| z.0 == id).map(|z| json!(z.2));
        }
        self.settings_view()["values"].get(path).cloned()
    }
}

fn default_value(k: &Kind) -> Value {
    match k {
        Kind::Text(d) | Kind::Color(d) => json!(d),
        Kind::Bool(b) => json!(b),
        Kind::Num(d) => json!(*d as i64),
    }
}
