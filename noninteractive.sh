#!/usr/bin/env bash
#
# Devill's Free Root -- non-interactive entry point.
#
# Usage:
#   bash noninteractive.sh                         # Ubuntu 24.04 (default)
#   bash noninteractive.sh ubuntu 22.04
#   bash noninteractive.sh debian 12
#   bash noninteractive.sh alpine 3.24
#   DEVIL_DISTRO=debian DEVIL_VERSION=11 bash noninteractive.sh
#
# The root filesystem is installed into the current directory.

set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" 2>/dev/null && pwd)"
DISTRO="${DEVIL_DISTRO:-${1:-ubuntu}}"
VERSION="${DEVIL_VERSION:-${2:-}}"

export DEVIL_DISTRO="$DISTRO"
if [ -n "$VERSION" ]; then
  export DEVIL_VERSION="$VERSION"
fi

exec bash "$SCRIPT_DIR/root.sh"
