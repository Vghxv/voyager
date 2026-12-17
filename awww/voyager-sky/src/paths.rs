//! Where voyager-sky keeps its files, by the XDG Base Directory spec.

use std::path::PathBuf;

/// `var`'s folder for voyager, or ~/`default`/voyager if it is unset, empty or relative.
fn dir(var: &str, default: &str) -> PathBuf {
    let base = std::env::var_os(var).map(PathBuf::from).filter(|p| p.is_absolute()).unwrap_or_else(|| {
        let home = std::env::var_os("HOME").map(PathBuf::from).unwrap_or_else(|| PathBuf::from("."));
        home.join(default)
    });
    base.join("voyager")
}

/// Installed, read-only: sky/.
pub fn data() -> PathBuf {
    dir("XDG_DATA_HOME", ".local/share")
}

/// Written by voyager-sky: view.json, and the wallpaper.png and lock.png rendered from it.
pub fn state() -> PathBuf {
    dir("XDG_STATE_HOME", ".local/state")
}

/// Written by the user: stars.json.
pub fn config() -> PathBuf {
    dir("XDG_CONFIG_HOME", ".config")
}
