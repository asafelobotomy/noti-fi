//! `notify share-watch`: who is reading a screen capture made by KWin or Hyprland's portal right now (notifd's AutoDnd.qml runs it).
//!
//! `pw-dump --monitor` prints the whole PipeWire graph as a JSON array, then one array of changes whenever something
//! changes (a removed object has `"info": null`). A video stream produced by KWin, or by
//! xdg-desktop-portal-hyprland (named `xdph-streaming-N`), means the screen or a window is being captured; the
//! programs reading it are found through the links from that stream to their nodes, and from those nodes to their clients.
//! On every change that alters the answer, one JSON list of program names goes to stdout. A stream nobody reads is not a
//! capture: KDE's remote-control sessions keep an idle one open.

use std::collections::{BTreeMap, BTreeSet};
use std::io::{BufRead, BufReader, Write};
use std::os::unix::process::CommandExt;
use std::process::{Command, Stdio};

use anyhow::Result;
use serde_json::Value;

/// The PipeWire graph as last reported, by object id.
#[derive(Default)]
pub struct Graph {
    objs: BTreeMap<i64, Value>,
}

fn props(o: &Value) -> &Value {
    &o["info"]["props"]
}

fn text(v: &Value) -> String {
    match v {
        Value::String(s) => s.clone(),
        Value::Null => String::new(),
        v => v.to_string(),
    }
}

impl Graph {
    /// Apply one array printed by `pw-dump`.
    pub fn apply(&mut self, batch: &Value) {
        for o in batch.as_array().into_iter().flatten() {
            let Some(id) = o["id"].as_i64() else { continue };
            if o["info"].is_null() {
                self.objs.remove(&id);
            } else {
                self.objs.insert(id, o.clone());
            }
        }
    }

    /// Programs reading one of the desktop's screen captures, sorted.
    pub fn readers(&self) -> Vec<String> {
        let mut out = BTreeSet::new();
        for (id, o) in &self.objs {
            let p = props(o);
            let class = text(&p["media.class"]);
            let who = ["application.name", "application.process.binary", "node.name", "media.name"]
                .iter()
                .map(|k| text(&p[*k]))
                .collect::<Vec<_>>()
                .join(" ")
                .to_lowercase();
            let kwin = class.starts_with("Stream/Output/Video") && who.contains("kwin");
            let hyprland = text(&p["node.name"]).starts_with("xdph-streaming");
            if o["type"] != "PipeWire:Interface:Node" || !(kwin || hyprland) {
                continue;
            }
            for l in self.objs.values() {
                let li = &l["info"];
                if l["type"] != "PipeWire:Interface:Link" || li["output-node-id"].as_i64() != Some(*id) {
                    continue;
                }
                let node = li["input-node-id"].as_i64().and_then(|n| self.objs.get(&n));
                let np = node.map(props).unwrap_or(&Value::Null);
                let client = np["client.id"].as_i64().and_then(|c| self.objs.get(&c));
                let cp = client.map(props).unwrap_or(&Value::Null);
                let name = [&cp["application.process.binary"], &cp["application.name"], &np["node.name"]]
                    .into_iter()
                    .map(text)
                    .find(|s| !s.is_empty())
                    .unwrap_or_else(|| "?".into());
                out.insert(name);
            }
        }
        out.into_iter().collect()
    }
}

/// Feed `pw-dump --monitor` lines through `graph`; returns each new answer that differs from the last one.
pub fn follow<R: BufRead>(src: R, mut emit: impl FnMut(&[String]) -> bool) {
    let mut graph = Graph::default();
    let mut last: Option<Vec<String>> = None;
    let mut buf = String::new();
    for line in src.lines() {
        let Ok(line) = line else { break };
        buf.push_str(&line);
        buf.push('\n');
        if line.trim_end() != "]" {
            continue;
        }
        let batch: Value = serde_json::from_str(&buf).unwrap_or(Value::Null);
        buf.clear();
        graph.apply(&batch);
        let r = graph.readers();
        if last.as_ref() != Some(&r) {
            if !emit(&r) {
                return;
            }
            last = Some(r);
        }
    }
    if last.is_none() {
        emit(&[]);
    }
}

pub fn run() -> Result<()> {
    let mut cmd = Command::new("pw-dump");
    cmd.arg("--monitor").stdout(Stdio::piped()).stderr(Stdio::null());
    // pw-dump goes when we do (Quickshell stops this process when screen-share detection is turned off).
    // SAFETY: prctl is async-signal-safe and touches no memory of ours.
    unsafe {
        cmd.pre_exec(|| {
            libc::prctl(libc::PR_SET_PDEATHSIG, libc::SIGTERM);
            Ok(())
        });
    }
    let mut out = std::io::stdout().lock();
    let mut emit = |r: &[String]| writeln!(out, "{}", serde_json::to_string(r).unwrap_or_else(|_| "[]".into())).and_then(|_| out.flush()).is_ok();
    match cmd.spawn() {
        Ok(mut child) => {
            if let Some(stdout) = child.stdout.take() {
                follow(BufReader::new(stdout), &mut emit);
            }
            let _ = child.kill();
            let _ = child.wait();
        }
        // no PipeWire tools: nobody is capturing, as far as we can tell
        Err(_) => {
            emit(&[]);
        }
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    fn kwin_stream(id: i64) -> Value {
        serde_json::json!({"id": id, "type": "PipeWire:Interface:Node",
            "info": {"props": {"media.class": "Stream/Output/Video", "node.name": "kwin_wayland screencast"}}})
    }

    fn collect(input: &str) -> Vec<Vec<String>> {
        let mut got = Vec::new();
        follow(input.as_bytes(), |r| {
            got.push(r.to_vec());
            true
        });
        got
    }

    #[test]
    fn reader_found_through_link_and_client() {
        let first = serde_json::json!([
            kwin_stream(40),
            {"id": 50, "type": "PipeWire:Interface:Client", "info": {"props": {"application.process.binary": "obs"}}},
            {"id": 41, "type": "PipeWire:Interface:Node", "info": {"props": {"media.class": "Stream/Input/Video", "client.id": 50}}},
        ]);
        let link = serde_json::json!([{"id": 60, "type": "PipeWire:Interface:Link", "info": {"output-node-id": 40, "input-node-id": 41}}]);
        let gone = serde_json::json!([{"id": 60, "info": null}]);
        let input = format!(
            "{}\n{}\n{}\n",
            serde_json::to_string_pretty(&first).unwrap(),
            serde_json::to_string_pretty(&link).unwrap(),
            serde_json::to_string_pretty(&gone).unwrap()
        );
        assert_eq!(collect(&input), vec![vec![], vec!["obs".to_string()], vec![]]);
    }

    #[test]
    fn a_window_shared_through_hyprlands_portal_counts() {
        let g = serde_json::json!([
            {"id": 40, "type": "PipeWire:Interface:Node", "info": {"props": {"media.class": "Video/Source", "node.name": "xdph-streaming-1"}}},
            {"id": 50, "type": "PipeWire:Interface:Client", "info": {"props": {"application.process.binary": "firefox"}}},
            {"id": 41, "type": "PipeWire:Interface:Node", "info": {"props": {"media.class": "Stream/Input/Video", "client.id": 50}}},
            {"id": 60, "type": "PipeWire:Interface:Link", "info": {"output-node-id": 40, "input-node-id": 41}},
        ]);
        assert_eq!(collect(&format!("{}\n", serde_json::to_string_pretty(&g).unwrap())), vec![vec!["firefox".to_string()]]);
    }

    #[test]
    fn idle_stream_and_other_streams_do_not_count() {
        let other = serde_json::json!([
            kwin_stream(40),
            {"id": 70, "type": "PipeWire:Interface:Node", "info": {"props": {"media.class": "Stream/Output/Video", "node.name": "webcam"}}},
            {"id": 71, "type": "PipeWire:Interface:Link", "info": {"output-node-id": 70, "input-node-id": 72}},
        ]);
        let input = format!("{}\n", serde_json::to_string_pretty(&other).unwrap());
        assert_eq!(collect(&input), vec![Vec::<String>::new()]);
    }

    #[test]
    fn unknown_reader_and_empty_input() {
        let g = serde_json::json!([kwin_stream(1), {"id": 2, "type": "PipeWire:Interface:Link", "info": {"output-node-id": 1, "input-node-id": 9}}]);
        assert_eq!(collect(&format!("{}\n", serde_json::to_string_pretty(&g).unwrap())), vec![vec!["?".to_string()]]);
        assert_eq!(collect(""), vec![Vec::<String>::new()]);
    }
}
