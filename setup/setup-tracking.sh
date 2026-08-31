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
# Then installs and enables two systemd user services. Safe to re-run.
# Existing tracking data in ~/.local/share/activitywatch is untouched.

set -euo pipefail

AWATCHER_VERSION="0.4.0"
# SHA-256 of the aw-awatcher.zip release asset for the version above.
AWATCHER_SHA256="8cdbb99916800bc509afc28785d85d5a1f74fdcea0d378d8019e2244df507eca"
SERVER_BIN="/opt/activitywatch/aw-server-rust/aw-server-rust"
LOCAL_BIN="$HOME/.local/bin"
UNITS_DIR="$HOME/.config/systemd/user"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

say() { printf '\033[1;36m[omalog]\033[0m %s\n' "$*"; }

# --- 1. aw-server-rust via AUR -------------------------------------------------

if [[ -x "$SERVER_BIN" ]]; then
    say "aw-server-rust already installed ($("$SERVER_BIN" --version 2>/dev/null || echo present))"
else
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
systemctl --user daemon-reload
systemctl --user enable --now aw-server-rust.service aw-awatcher.service

# --- 4. silence the ActivityWatch bundle's own watchers --------------------------
#
# The activitywatch-bin package autostarts aw-qt, which spawns its Python
# aw-watcher-window / aw-watcher-afk. They write into the SAME buckets as
# awatcher (aw-watcher-window_<host>, aw-watcher-afk_<host>); the bundle's
# window watcher can't read focused windows on Wayland (it records
# app="unknown" forever) and its AFK watcher reports "afk" regardless of
# input — together they corrupt everything this plugin displays. The
# aw-server-rust + awatcher services installed above replace that stack.

for pid in $(pgrep -f '/opt/activitywatch/aw-qt/' || true); do
    say "stopping aw-qt (pid $pid) — it respawns the conflicting bundle watchers"
    kill "$pid" 2>/dev/null || true
done
sleep 1
for pid in $(pgrep -f '/opt/activitywatch/aw-watcher-(window|afk)/' || true); do
    say "stopping ActivityWatch bundle watcher (pid $pid) — it conflicts with awatcher"
    kill "$pid" 2>/dev/null || true
done

AUTOSTART_OVERRIDE="$HOME/.config/autostart/aw-qt.desktop"
if [[ -f /etc/xdg/autostart/aw-qt.desktop && ! -f "$AUTOSTART_OVERRIDE" ]]; then
    mkdir -p "$HOME/.config/autostart"
    printf '[Desktop Entry]\nType=Application\nName=aw-qt\nHidden=true\n' \
        > "$AUTOSTART_OVERRIDE"
    say "disabled the aw-qt tray autostart (its watchers corrupt tracking; see README)"
fi

say "tracking is running. The database lives in"
say "  ~/.local/share/activitywatch/aw-server-rust/sqlite.db"
say "Optional: install the ActivityWatch Web Extension in your browser for domain tracking."
