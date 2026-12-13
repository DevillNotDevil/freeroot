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

# Which shell to start when no command is given.
DISTRO=""
if [ -r "$ROOTFS_DIR/.distro" ]; then
  read -r DISTRO _ < "$ROOTFS_DIR/.distro" || DISTRO=""
fi

binds="-b /dev -b /sys -b /proc"
if [ -e /etc/resolv.conf ]; then
  binds="$binds -b /etc/resolv.conf"
fi

# Keep the host environment out of the guest (see root.sh).
HOME=/root
USER=root
LOGNAME=root
TERM="${TERM:-xterm}"
LANG=C.UTF-8
case "$DISTRO" in
  alpine) SHELL=/bin/ash ;;
  *)      SHELL=/bin/bash ;;
esac
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export HOME USER LOGNAME TERM LANG SHELL PATH
unset LC_ALL LD_PRELOAD LD_LIBRARY_PATH 2>/dev/null || true

# proot's default command is /bin/sh, ignoring $SHELL; start the distro shell
# explicitly when no command was supplied (accept symlinks such as Alpine's
# /bin/ash -> /bin/busybox).
shell_bin="$SHELL"
[ -e "$ROOTFS_DIR$shell_bin" ] || [ -L "$ROOTFS_DIR$shell_bin" ] || shell_bin=/bin/sh
if [ "$#" -eq 0 ]; then
  set -- "$shell_bin"
fi

# shellcheck disable=SC2086
exec "$PROOT_BIN" --rootfs="$ROOTFS_DIR" -0 -w /root $binds --kill-on-exit "$@"
