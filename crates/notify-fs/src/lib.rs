//! uQ's file helpers, from uQ's `native/uq-fs` (`uq_fs.rs`, vendored unchanged and pinned in
//! `uq/native.toml`; `scripts/check-uq-native.sh` checks it): the all-or-nothing file write,
//! "is this program installed", the XDG folders and percent-decoding.

#[rustfmt::skip]
mod uq_fs;

pub use uq_fs::*;
