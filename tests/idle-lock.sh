#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."
XDG_RUNTIME_DIR=$(mktemp -d)
export XDG_RUNTIME_DIR WAYLAND_DISPLAY=unused
export SWAYSOCK=$XDG_RUNTIME_DIR/sway.sock
trap 'rm -rf "$XDG_RUNTIME_DIR"' EXIT

# Simulate the daemon keeping the inherited descriptor after readiness.
swaylock() {
  [[ ! -e $XDG_RUNTIME_DIR/pid ]] || return 1
  sleep 10 &
  echo $! >"$XDG_RUNTIME_DIR/pid"
}
export -f swaylock

# A failed attempt may still hold its shared probe when readiness arrives.
exec 8>"$SWAYSOCK.lock"
flock -sn 8
sleep 0.2 &
exec 8>&-
bin/idle-suspend-policy --lock
bin/idle-suspend-policy --lock
if SWAYSOCK=$XDG_RUNTIME_DIR/other bin/idle-suspend-policy --lock; then exit 1; fi
kill "$(cat "$XDG_RUNTIME_DIR/pid")"
sleep 0.1
if bin/idle-suspend-policy --lock; then exit 1; fi
