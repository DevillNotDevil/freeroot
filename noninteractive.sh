#!/usr/bin/env bash
#
# Devill's Free Root -- non-interactive entry point.
#
# Usage:
#   bash noninteractive.sh                 # Ubuntu (default)
#   bash noninteractive.sh debian
#   DEVIL_DISTRO=alpine bash noninteractive.sh
#
# The root filesystem is installed into the current directory.

set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" 2>/dev/null && pwd)"
DISTRO="${DEVIL_DISTRO:-${1:-ubuntu}}"

export DEVIL_DISTRO="$DISTRO"
exec bash "$SCRIPT_DIR/devill.sh"
