//! uQ's log format and crash records, from uQ's `native/uq-diag` (`uq_diag.rs`, vendored unchanged:
//! copy a new release over it, `scripts/check-uq-diag.sh` checks it). noti-fi's codes are in
//! `uq/diag/noti-fi.toml`.

#[rustfmt::skip]
mod uq_diag;

pub use uq_diag::*;

/// Tell systemd this service is ready (Type=notify). Nothing to do when systemd didn't start it.
pub fn sd_ready() -> std::io::Result<()> {
    use std::os::unix::net::UnixDatagram;
    let Some(sock) = std::env::var_os("NOTIFY_SOCKET") else { return Ok(()) };
    let d = UnixDatagram::unbound()?;
    let s = sock.to_string_lossy();
    if let Some(abs) = s.strip_prefix('@') {
        use std::os::linux::net::SocketAddrExt;
        let addr = std::os::unix::net::SocketAddr::from_abstract_name(abs.as_bytes())?;
        d.send_to_addr(b"READY=1", &addr)?;
    } else {
        d.send_to(b"READY=1", &*s)?;
    }
    Ok(())
}
