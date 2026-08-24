#!/usr/bin/env bash
# Sets up the ActivityWatch tracking backend this plugin reads from:
#
#   1. aw-server-rust  — from the AUR `activitywatch-bin` package
#   2. awatcher        — prebuilt window/AFK watcher for Wayland, from
#                        https://github.com/2e3s/awatcher/releases (the AUR
#                        aw-awatcher package currently fails to build);
#                        downloaded over HTTPS and verified against a pinned
#                        SHA-256 checksum before anything is installed
#
# Both of those are x86_64-only. On other architectures (aarch64 / Apple
# Silicon under Asahi) build them yourself and drop the binaries in
# ~/.local/bin as aw-server-rust and aw-awatcher — see README — and this
# script uses them instead of installing anything. A locally built
# ~/.local/bin/aw-server-rust is preferred on every architecture.
#
# Then installs and enables two systemd user services. Safe to re-run.
# Existing tracking data in ~/.local/share/activitywatch is untouched.

set -euo pipefail

AWATCHER_VERSION="0.4.0"
# SHA-256 of the aw-awatcher.zip release asset for the version above.
AWATCHER_SHA256="8cdbb99916800bc509afc28785d85d5a1f74fdcea0d378d8019e2244df507eca"
AUR_SERVER_BIN="/opt/activitywatch/aw-server-rust/aw-server-rust"
LOCAL_BIN="$HOME/.local/bin"
LOCAL_SERVER_BIN="$LOCAL_BIN/aw-server-rust"
ARCH="$(uname -m)"
UNITS_DIR="$HOME/.config/systemd/user"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

say() { printf '\033[1;36m[omalog]\033[0m %s\n' "$*"; }

# True when the binary exists AND runs on this machine. An x86_64 binary on an
# aarch64 box is executable (+x) yet fails with "Exec format error", which
# otherwise looks exactly like a working install.
runs() { [[ -x "$1" ]] && "$1" --version >/dev/null 2>&1; }

build_hint() {
    say "prebuilt ActivityWatch binaries only exist for x86_64 (this machine is $ARCH)."
    say "Build aw-server-rust and awatcher from source and install them as"
    say "  $LOCAL_SERVER_BIN  and  $LOCAL_BIN/aw-awatcher"
    say "then re-run this script. Steps are in the README under 'ARM64 / Apple Silicon'."
}

# --- 1. aw-server-rust: local build, else AUR ----------------------------------

if runs "$LOCAL_SERVER_BIN"; then
    SERVER_BIN="$LOCAL_SERVER_BIN"
    say "using locally built aw-server-rust ($("$SERVER_BIN" --version 2>/dev/null))"
elif runs "$AUR_SERVER_BIN"; then
    SERVER_BIN="$AUR_SERVER_BIN"
    say "aw-server-rust already installed ($("$SERVER_BIN" --version 2>/dev/null))"
else
    SERVER_BIN="$AUR_SERVER_BIN"
    if [[ "$ARCH" != "x86_64" ]]; then
        # The AUR activitywatch-bin package is arch=('x86_64') and ships x86_64
        # binaries; installing it here only produces a crash-looping service.
        build_hint
        exit 1
    fi
    if ! command -v yay >/dev/null 2>&1; then
        say "yay (or another AUR helper) is required to install activitywatch-bin."
        say "Install it, or build aw-server-rust from https://github.com/ActivityWatch/aw-server-rust"
        exit 1
    fi
    say "installing activitywatch-bin from AUR (needs your sudo password)..."
    # Drop the noise makepkg prints while splitting the optional -debug
    # package (bundled binaries ship without debug symbols). Everything
    # else — prompts, progress, real errors — still streams through.
    noise='gdb-add-index|Was there no debuginfo|No debugging symbols|Error while writing index'
    set +o pipefail   # grep -v exits 1 if it filters every line
    yay -S --needed activitywatch-bin 2>&1 | grep -vE "$noise"
    yay_rc="${PIPESTATUS[0]}"
    set -o pipefail
    if [[ "$yay_rc" -ne 0 ]]; then
        say "activitywatch-bin install failed (exit $yay_rc)."
        say "Run 'yay -S activitywatch-bin' manually to see the full output, then re-run this script."
        exit "$yay_rc"
    fi
fi

# --- 2. awatcher release binary -------------------------------------------------

if [[ -x "$LOCAL_BIN/aw-awatcher" && "$("$LOCAL_BIN/aw-awatcher" --version 2>/dev/null || true)" == *"$AWATCHER_VERSION"* ]]; then
    say "aw-awatcher $AWATCHER_VERSION already installed"
elif [[ "$ARCH" != "x86_64" ]]; then
    # The release zip contains an x86_64 binary only.
    build_hint
    exit 1
else
    say "downloading awatcher v$AWATCHER_VERSION..."
    mkdir -p "$LOCAL_BIN"
    tmp="$(mktemp -d)"
    curl -fsSL --max-time 120 -o "$tmp/aw-awatcher.zip" \
        "https://github.com/2e3s/awatcher/releases/download/v$AWATCHER_VERSION/aw-awatcher.zip"
    echo "${AWATCHER_SHA256}  $tmp/aw-awatcher.zip" | sha256sum -c - >/dev/null \
        || { say "checksum mismatch — refusing to install"; rm -rf "$tmp"; exit 1; }
    unzip -o -q "$tmp/aw-awatcher.zip" -d "$tmp"
    install -m 755 "$tmp/aw-awatcher" "$LOCAL_BIN/aw-awatcher"
    rm -rf "$tmp"
    say "installed $LOCAL_BIN/aw-awatcher ($("$LOCAL_BIN/aw-awatcher" --version))"
fi

# --- 3. systemd user services ----------------------------------------------------

mkdir -p "$UNITS_DIR"
install -m 644 "$SCRIPT_DIR/aw-server-rust.service" "$UNITS_DIR/aw-server-rust.service"
install -m 644 "$SCRIPT_DIR/aw-awatcher.service" "$UNITS_DIR/aw-awatcher.service"
# Point the server unit at whichever aw-server-rust was selected above.
sed -i "s|^ExecStart=.*|ExecStart=$SERVER_BIN --port 5600|" "$UNITS_DIR/aw-server-rust.service"
systemctl --user daemon-reload
systemctl --user enable --now aw-server-rust.service aw-awatcher.service

say "tracking is running. The database lives in"
say "  ~/.local/share/activitywatch/aw-server-rust/sqlite.db"
say "Optional: install the ActivityWatch Web Extension in your browser for domain tracking."
