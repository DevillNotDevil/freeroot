#!/usr/bin/env bash
#
# Devill's Free Root -- instant root launcher.
#
# Enter an already-installed environment as uid 0 without re-running the
# installer, downloading anything or showing the distro menu.
#
# Usage:
#   bash suroot.sh                  # interactive root shell
#   bash suroot.sh id -u            # run one command as root
#   bash suroot.sh sh -c 'apt update'
#   DEVIL_ROOT=~/freeroot bash suroot.sh
#
# The environment is taken from the current directory, or from the directory
# containing this script when it is run from elsewhere.

set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" 2>/dev/null && pwd)"

die() { printf 'suroot: %s\n' "$*" >&2; exit 1; }

case "${1:-}" in
  -h|--help)
    cat <<'EOF'
Usage: bash suroot.sh [COMMAND [ARG...]]

Enters an installed Devill's Free Root environment as uid 0. With no
COMMAND an interactive shell is started.

Environment:
  DEVIL_ROOT   path to the installed environment (default: current directory)

Examples:
  bash suroot.sh
  bash suroot.sh id -u
  bash suroot.sh sh -c 'apt update'
EOF
    exit 0
    ;;
esac

if [ -n "${DEVIL_ROOT:-}" ]; then
  ROOTFS_DIR="$(cd "$DEVIL_ROOT" 2>/dev/null && pwd)" ||
    die "DEVIL_ROOT '$DEVIL_ROOT' does not exist."
else
  ROOTFS_DIR="$(pwd)"
  if [ ! -f "$ROOTFS_DIR/.installed" ] && [ -n "$SCRIPT_DIR" ] && [ -f "$SCRIPT_DIR/.installed" ]; then
    ROOTFS_DIR="$SCRIPT_DIR"
  fi
fi

[ -f "$ROOTFS_DIR/.installed" ] ||
  die "no installed environment in $ROOTFS_DIR (run 'bash root.sh' first, or set DEVIL_ROOT)."

PROOT_BIN="$ROOTFS_DIR/usr/local/bin/proot"
[ -x "$PROOT_BIN" ] ||
  die "proot is missing from $ROOTFS_DIR (run 'bash root.sh' once to restore it)."

binds="-b /dev -b /sys -b /proc"
if [ -e /etc/resolv.conf ]; then
  binds="$binds -b /etc/resolv.conf"
fi

# shellcheck disable=SC2086
exec "$PROOT_BIN" --rootfs="$ROOTFS_DIR" -0 -w /root $binds --kill-on-exit "$@"
