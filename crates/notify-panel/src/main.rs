//! noti-fi (notification fidelity): a native Plasma control panel for notifd.
//!
//! Command line (for tests and quick looks):
//!   --page=history   --quit-after=N   --report   --selftest

mod model;
mod theme;

use notify_panel_core::shell::{self, Claim};

use cxx_qt_lib::{QGuiApplication, QQmlApplicationEngine, QQuickStyle, QString, QUrl};

const HELP: &str = "Usage: notify-panel [OPTION]...

noti-fi's settings window (the `notify` command does the same from a terminal).

  --page=NAME     open on a page (overview, history, ...)
  --background    start hidden in the tray
  --quit-after=N  quit after N seconds
  --report        print a JSON summary on exit
  -V, --version   print the version
  -h, --help      print this help
";

/// `--version` and `--help` answer on the terminal, before anything needs a display.
fn answer_version_or_help() {
    for a in std::env::args_os().skip(1) {
        match a.to_str() {
            Some("--version" | "-V") => println!("notify-panel {}", env!("CARGO_PKG_VERSION")),
            Some("--help" | "-h") => print!("{HELP}"),
            _ => continue,
        }
        std::process::exit(0);
    }
}

fn main() {
    notify_diag::init("notify-panel", "warn");
    answer_version_or_help();
    // only one panel: a second launch asks the first to come forward (from the tray, the launcher, or login) and exits
    match shell::instance_socket().map(|s| shell::claim_instance(&s)) {
        Some(Ok(Claim::Other)) => return,
        Some(Ok(Claim::First(l))) => *model::INSTANCE_LISTENER.lock().unwrap() = Some(l),
        Some(Err(e)) => tracing::warn!("[NOTIFI-008] could not check for a running panel ({e}); starting anyway"),
        None => {}
    }
    let mut app = QGuiApplication::new();
    if let Some(mut app) = app.as_mut() {
        app.as_mut().set_application_name(&QString::from("notify"));
        app.as_mut().set_organization_name(&QString::from("notify"));
        app.as_mut().set_application_version(&QString::from(env!("CARGO_PKG_VERSION")));
    }
    QGuiApplication::set_desktop_file_name(&QString::from("org.notify.Panel"));
    // follow the Plasma theme (Breeze, your accent colour and fonts)
    QQuickStyle::set_style(&QString::from("org.kde.desktop"));

    // under uQ, follow its theme live (colours, icons, font); elsewhere nothing changes
    theme::ffi::notifi_follow_uq_theme();
    // scrolling a page never changes the settings the pointer passes over
    theme::ffi::uqwheel_guard_quick();

    let mut engine = QQmlApplicationEngine::new();
    if let Some(mut engine) = engine.as_mut() {
        engine.as_mut().load(&QUrl::from("qrc:/qt/qml/org/notify/panel/qml/Main.qml"));
    }
    if let Some(app) = app.as_mut() {
        app.exec();
    }
}
