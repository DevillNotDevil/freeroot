#!/usr/bin/env bash
#
# Devill's Free Root
# Fake root (uid 0) for Ubuntu, Debian and Alpine via proot.
#
# Inspired by foxytouxxx/freeroot (MIT).
# proot is free software under the GNU GPL v2 -- see NOTICE.

set -u

ROOTFS_DIR="$(pwd)"
SCRIPT_DIR="$(cd "$(dirname "$0")" 2>/dev/null && pwd)"
MARKER="$ROOTFS_DIR/.installed"
DISTRO_FILE="$ROOTFS_DIR/.distro"
PROOT_BIN="$ROOTFS_DIR/usr/local/bin/proot"
ARCHIVE="$ROOTFS_DIR/.devill-rootfs.tar.gz"
MAX_RETRIES=50
FALLBACK_PROOT_URL="https://raw.githubusercontent.com/foxytouxxx/freeroot/main"

# ---------------------------------------------------------------------------
# Output helpers
# ---------------------------------------------------------------------------
if [ -t 1 ]; then
  C_CYAN=$'\033[0;36m'
  C_WHITE=$'\033[0;37m'
  C_GREEN=$'\033[0;32m'
  C_RED=$'\033[0;31m'
  C_BOLD=$'\033[1m'
  C_RESET=$'\033[0m'
else
  C_CYAN=''; C_WHITE=''; C_GREEN=''; C_RED=''; C_BOLD=''; C_RESET=''
fi

say()  { printf '%s\n' "$*"; }
good() { printf '%s%s%s\n' "$C_GREEN" "$*" "$C_RESET"; }
warn() { printf '%swarning:%s %s\n' "$C_RED" "$C_RESET" "$*" >&2; }
die()  { printf '%serror:%s %s\n' "$C_RED" "$C_RESET" "$*" >&2; exit 1; }

banner() {
  printf '%s' "$C_CYAN"
  cat <<'EOF'

#####################################################################
#                                                                   #
#      ____             _ _ _     _____                             #
#     |  _ \  _____   _(_) | |   |  ___| __ ___  ___                #
#     | | | |/ _ \ \ / / | | |   | |_ | '__/ _ \/ _ \               #
#     | |_| |  __/\ V /| | | |   |  _|| | |  __/  __/               #
#     |____/ \___| \_/ |_|_|_|   |_|  |_|  \___|\___|               #
#                                                                   #
#              D E V I L ' S   F R E E   R O O T                   #
#          fake root for Ubuntu / Debian / Alpine via proot         #
#                                                                   #
#####################################################################
EOF
  printf '%s\n' "$C_RESET"
}

usage() {
  cat <<'EOF'
Usage: bash devill.sh [DISTRO]

  DISTRO is one of: ubuntu, debian, alpine.
  Without a DISTRO the installer shows a menu.

Environment:
  DEVIL_DISTRO          pick a distro without the menu
  DEVIL_PROOT_URL_BASE  alternate download base for the proot binary

The root filesystem is installed into the CURRENT directory, so run this
inside a dedicated folder. Running it again boots the existing environment.
EOF
}

# ---------------------------------------------------------------------------
# Platform detection
# ---------------------------------------------------------------------------
detect_arch() {
  case "$(uname -m)" in
    x86_64|amd64)
      ARCH=x86_64
      UBUNTU_ARCH=amd64
      DEBIAN_BRANCH=dist-amd64
      ALPINE_ARCH=x86_64
      ;;
    aarch64|arm64)
      ARCH=aarch64
      UBUNTU_ARCH=arm64
      DEBIAN_BRANCH=dist-arm64v8
      ALPINE_ARCH=aarch64
      ;;
    *)
      die "Unsupported CPU architecture '$(uname -m)'. Supported: x86_64 (amd64) and aarch64 (arm64)."
      ;;
  esac
}

# ---------------------------------------------------------------------------
# Downloads and verification
# ---------------------------------------------------------------------------
fetch() {
  url="$1"
  dest="$2"
  attempt=1

  if ! command -v curl >/dev/null 2>&1 && ! command -v wget >/dev/null 2>&1; then
    die "curl or wget is required to download the root filesystem."
  fi

  while [ "$attempt" -le "$MAX_RETRIES" ]; do
    if command -v curl >/dev/null 2>&1; then
      if curl -fL --progress-bar --connect-timeout 10 --retry 2 --retry-delay 2 \
           -o "$dest" "$url"; then
        return 0
      fi
    else
      if wget --tries=3 --timeout=15 --no-hsts -O "$dest" "$url"; then
        return 0
      fi
    fi
    rm -f "$dest"
    attempt=$((attempt + 1))
    [ "$attempt" -le "$MAX_RETRIES" ] && sleep 2
  done
  return 1
}

sha256_of() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | awk '{print $1}'
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$1" | awk '{print $1}'
  elif command -v busybox >/dev/null 2>&1; then
    busybox sha256sum "$1" | awk '{print $1}'
  else
    return 1
  fi
}

verify_sha256() {
  file="$1"
  sums_url="$2"
  name="$3"
  sums="$file.sums"

  if ! fetch "$sums_url" "$sums"; then
    warn "Could not download the checksum file; skipping verification."
    return 0
  fi

  expected="$(awk -v n="$name" '{ f = $2; sub(/^\*/, "", f); if (f == n) { print $1; exit } }' "$sums")"
  rm -f "$sums"

  if [ -z "$expected" ]; then
    warn "No checksum entry for $name; skipping verification."
    return 0
  fi

  if ! actual="$(sha256_of "$file")"; then
    warn "No sha256 tool found; skipping verification."
    return 0
  fi

  if [ "$actual" != "$expected" ]; then
    rm -f "$file"
    die "Checksum mismatch for $name (expected $expected, got $actual)."
  fi
  good "Checksum verified."
}

# ---------------------------------------------------------------------------
# Distro metadata
# ---------------------------------------------------------------------------
set_distro() {
  case "$1" in
    ubuntu|Ubuntu|UBUNTU) DISTRO=ubuntu ;;
    debian|Debian|DEBIAN) DISTRO=debian ;;
    alpine|Alpine|ALPINE) DISTRO=alpine ;;
    *) return 1 ;;
  esac
}

distro_label() {
  case "$DISTRO" in
    ubuntu) printf 'Ubuntu 22.04 LTS' ;;
    debian) printf 'Debian 12 (Bookworm)' ;;
    alpine) printf 'Alpine Linux 3.25' ;;
    *)      printf '%s' "$DISTRO" ;;
  esac
}

rootfs_url() {
  case "$DISTRO" in
    ubuntu)
      printf '%s' "https://cdimage.ubuntu.com/ubuntu-base/releases/22.04/release/ubuntu-base-22.04.5-base-${UBUNTU_ARCH}.tar.gz"
      ;;
    debian)
      printf '%s' "https://raw.githubusercontent.com/debuerreotype/docker-debian-artifacts/${DEBIAN_BRANCH}/bookworm/oci/blobs/rootfs.tar.gz"
      ;;
    alpine)
      printf '%s' "https://dl-cdn.alpinelinux.org/alpine/v3.25/releases/${ALPINE_ARCH}/alpine-minirootfs-3.25.0-${ALPINE_ARCH}.tar.gz"
      ;;
  esac
}

checksum_url() {
  case "$DISTRO" in
    ubuntu)
      printf '%s' "https://cdimage.ubuntu.com/ubuntu-base/releases/22.04/release/SHA256SUMS"
      ;;
    alpine)
      printf '%s.sha256' "$(rootfs_url)"
      ;;
    *)
      printf '%s' ""
      ;;
  esac
}

choose_distro() {
  if [ -n "${DEVIL_DISTRO:-}" ]; then
    set_distro "$DEVIL_DISTRO" || die "Unknown DEVIL_DISTRO '$DEVIL_DISTRO'. Use ubuntu, debian or alpine."
    return 0
  fi

  [ -t 0 ] || die "No distribution selected and stdin is not a terminal. Pass one of: ubuntu, debian, alpine."

  while :; do
    printf '%sChoose a distribution to install:%s\n' "$C_BOLD" "$C_RESET"
    printf '  1) Ubuntu 22.04 LTS    %s(glibc / apt, ~85 MB)%s\n' "$C_WHITE" "$C_RESET"
    printf '  2) Debian 12 Bookworm  %s(glibc / apt, ~130 MB)%s\n' "$C_WHITE" "$C_RESET"
    printf '  3) Alpine 3.25         %s(musl  / apk, ~11 MB)%s\n' "$C_WHITE" "$C_RESET"
    printf 'Choice [1-3] (default 1): '
    read -r answer || exit 1
    case "${answer:-1}" in
      1) DISTRO=ubuntu; return 0 ;;
      2) DISTRO=debian; return 0 ;;
      3) DISTRO=alpine; return 0 ;;
      *) warn "Invalid choice '$answer'." ;;
    esac
  done
}

detect_distro() {
  if [ -f "$ROOTFS_DIR/etc/alpine-release" ]; then
    DISTRO=alpine
    return 0
  fi
  if [ -f "$ROOTFS_DIR/etc/os-release" ]; then
    id="$(sed -n 's/^ID=//p' "$ROOTFS_DIR/etc/os-release" | tr -d '"' | head -n 1)"
    set_distro "$id" && return 0
  fi
  DISTRO=""
  return 1
}

# ---------------------------------------------------------------------------
# Installation
# ---------------------------------------------------------------------------
install_rootfs() {
  url="$(rootfs_url)"
  name="${url##*/}"
  csum="$(checksum_url)"

  say "Installing $(distro_label) root filesystem..."
  say "  $url"

  if ! fetch "$url" "$ARCHIVE"; then
    rm -f "$ARCHIVE"
    die "Download failed after $MAX_RETRIES attempts. Check your connection and try again."
  fi
  [ -s "$ARCHIVE" ] || die "Downloaded archive is empty."

  if [ -n "$csum" ]; then
    verify_sha256 "$ARCHIVE" "$csum" "$name"
  fi

  say "Extracting root filesystem (this can take a minute)..."
  if ! tar -xf "$ARCHIVE" -C "$ROOTFS_DIR"; then
    rm -f "$ARCHIVE"
    die "Failed to extract $name."
  fi
  rm -f "$ARCHIVE"

  [ -d "$ROOTFS_DIR/etc" ] || die "The archive did not extract a usable root filesystem."
}

install_proot() {
  mkdir -p "$ROOTFS_DIR/usr/local/bin"
  [ -x "$PROOT_BIN" ] && return 0

  say "Installing proot ($ARCH)..."

  if [ -n "$SCRIPT_DIR" ] && [ -f "$SCRIPT_DIR/proot-$ARCH" ]; then
    cp "$SCRIPT_DIR/proot-$ARCH" "$PROOT_BIN" || die "Could not copy the bundled proot binary."
  else
    base="${DEVIL_PROOT_URL_BASE:-$FALLBACK_PROOT_URL}"
    if ! fetch "$base/proot-$ARCH" "$PROOT_BIN"; then
      rm -f "$PROOT_BIN"
      die "Could not install the proot binary."
    fi
  fi

  chmod 755 "$PROOT_BIN" || die "Could not make proot executable."
}

setup_rootfs() {
  mkdir -p "$ROOTFS_DIR/root" "$ROOTFS_DIR/usr/local/bin"
  printf 'nameserver 1.1.1.1\nnameserver 1.0.0.1\n' > "$ROOTFS_DIR/etc/resolv.conf"
  printf '%s\n' "$DISTRO" > "$DISTRO_FILE"
  touch "$MARKER"
}

boot() {
  [ -x "$PROOT_BIN" ] || die "proot binary is missing: $PROOT_BIN"

  binds="-b /dev -b /sys -b /proc"
  if [ -e /etc/resolv.conf ]; then
    binds="$binds -b /etc/resolv.conf"
  fi

  good "Starting $(distro_label) as fake root (uid 0). Type 'exit' to leave."
  # shellcheck disable=SC2086
  exec "$PROOT_BIN" --rootfs="$ROOTFS_DIR" -0 -w /root $binds --kill-on-exit
}

# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------
main() {
  case "${1:-}" in
    -h|--help) usage; exit 0 ;;
  esac

  DISTRO=""
  if [ -n "${DEVIL_DISTRO:-}" ]; then
    set_distro "$DEVIL_DISTRO" || die "Unknown DEVIL_DISTRO '$DEVIL_DISTRO'. Use ubuntu, debian or alpine."
  elif [ -n "${1:-}" ]; then
    set_distro "$1" || die "Unknown distribution '$1'. Use ubuntu, debian or alpine."
  fi

  detect_arch
  banner

  if [ -f "$MARKER" ]; then
    installed="$(cat "$DISTRO_FILE" 2>/dev/null || true)"
    if [ -n "$installed" ] && set_distro "$installed"; then
      :
    else
      detect_distro || DISTRO=ubuntu
      printf '%s\n' "$DISTRO" > "$DISTRO_FILE"
    fi

    if [ -n "${DEVIL_DISTRO:-}" ] || [ -n "${1:-}" ]; then
      requested="$(printf '%s' "${DEVIL_DISTRO:-$1}" | tr '[:upper:]' '[:lower:]')"
      case "$requested" in
        ubuntu|debian|alpine) ;;
        *) requested="" ;;
      esac
      if [ -n "$requested" ] && [ "$requested" != "$DISTRO" ]; then
        warn "This folder already contains $(distro_label); booting it instead."
        warn "Use a fresh folder to install $requested."
      fi
    fi

    [ -x "$PROOT_BIN" ] || install_proot
    boot
  fi

  choose_distro
  say "Selected: $(distro_label)"
  install_rootfs
  install_proot
  setup_rootfs

  good "Installation complete."
  boot
}

main "$@"
