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
FALLBACK_PROOT_URL="https://raw.githubusercontent.com/DevillNotDevil/freeroot/main"
DOCKER_REGISTRY="https://registry-1.docker.io/v2/library/debian"
DOCKER_IMAGE="bullseye-slim"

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
Usage: bash root.sh [DISTRO] [RELEASE]

  DISTRO    ubuntu | debian | alpine
  RELEASE   ubuntu: 24.04, 22.04, 20.04
            debian: 13, 12, 11
            alpine: 3.25, 3.24, 3.23

  Without arguments the installer shows a menu. If a DISTRO is given but
  no RELEASE, the newest supported release of that distro is installed.

Environment:
  DEVIL_DISTRO          distribution (ubuntu, debian or alpine)
  DEVIL_VERSION         release (24.04, 22.04, 13, 12, 3.25, ...)
  DEVIL_PROOT_URL_BASE  alternate download base for the proot binary

Examples:
  bash root.sh ubuntu 22.04
  bash root.sh debian 12
  bash root.sh alpine 3.24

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
      DEBIAN_ARCH=amd64
      DEBIAN_BRANCH=dist-amd64
      ALPINE_ARCH=x86_64
      ;;
    aarch64|arm64)
      ARCH=aarch64
      UBUNTU_ARCH=arm64
      DEBIAN_ARCH=arm64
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
  auth="${3:-}"
  attempt=1

  if ! command -v curl >/dev/null 2>&1 && ! command -v wget >/dev/null 2>&1; then
    die "curl or wget is required to download the root filesystem."
  fi

  while [ "$attempt" -le "$MAX_RETRIES" ]; do
    if command -v curl >/dev/null 2>&1; then
      if [ -n "$auth" ]; then
        if curl -fL --progress-bar --connect-timeout 10 --retry 2 --retry-delay 2 \
             -H "Authorization: Bearer $auth" -o "$dest" "$url"; then
          return 0
        fi
      elif curl -fL --progress-bar --connect-timeout 10 --retry 2 --retry-delay 2 \
             -o "$dest" "$url"; then
        return 0
      fi
    else
      if [ -n "$auth" ]; then
        if wget --tries=3 --timeout=15 --no-hsts --header="Authorization: Bearer $auth" \
             -O "$dest" "$url"; then
          return 0
        fi
      elif wget --tries=3 --timeout=15 --no-hsts -O "$dest" "$url"; then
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

releases_for() {
  case "$1" in
    ubuntu) printf '24.04 22.04 20.04' ;;
    debian) printf '13 12 11' ;;
    alpine) printf '3.25 3.24 3.23' ;;
  esac
}

default_release() {
  case "$1" in
    ubuntu) printf '24.04' ;;
    debian) printf '13' ;;
    alpine) printf '3.25' ;;
  esac
}

release_supported() {
  # Word splitting is intentional: releases_for returns a space-separated list.
  # shellcheck disable=SC2046
  for r in $(releases_for "$1"); do
    [ "$r" = "$2" ] && return 0
  done
  return 1
}

distro_label() {
  case "$DISTRO" in
    ubuntu)
      case "$RELEASE" in
        24.04) printf 'Ubuntu 24.04 LTS' ;;
        22.04) printf 'Ubuntu 22.04 LTS' ;;
        20.04) printf 'Ubuntu 20.04 LTS' ;;
        *)     printf 'Ubuntu %s' "$RELEASE" ;;
      esac
      ;;
    debian)
      case "$RELEASE" in
        13) printf 'Debian 13 (Trixie)' ;;
        12) printf 'Debian 12 (Bookworm)' ;;
        11) printf 'Debian 11 (Bullseye)' ;;
        *)  printf 'Debian %s' "$RELEASE" ;;
      esac
      ;;
    alpine)
      printf 'Alpine Linux %s' "$RELEASE"
      ;;
    *)
      printf '%s' "$DISTRO"
      ;;
  esac
}

ubuntu_base_version() {
  case "$RELEASE" in
    24.04) printf '24.04.5' ;;
    22.04) printf '22.04.5' ;;
    20.04) printf '20.04.5' ;;
  esac
}

debian_suite() {
  case "$RELEASE" in
    13) printf 'trixie' ;;
    12) printf 'bookworm' ;;
    11) printf 'bullseye' ;;
  esac
}

alpine_patch() {
  case "$RELEASE" in
    3.25) printf '3.25.0' ;;
    3.24) printf '3.24.4' ;;
    3.23) printf '3.23.8' ;;
  esac
}

rootfs_url() {
  case "$DISTRO" in
    ubuntu)
      printf '%s' "https://cdimage.ubuntu.com/ubuntu-base/releases/${RELEASE}/release/ubuntu-base-$(ubuntu_base_version)-base-${UBUNTU_ARCH}.tar.gz"
      ;;
    debian)
      if [ "$RELEASE" = "11" ]; then
        # Debian 11 minimal rootfs is pulled from Docker Hub instead.
        printf '%s' ""
      else
        printf '%s' "https://raw.githubusercontent.com/debuerreotype/docker-debian-artifacts/${DEBIAN_BRANCH}/$(debian_suite)/oci/blobs/rootfs.tar.gz"
      fi
      ;;
    alpine)
      printf '%s' "https://dl-cdn.alpinelinux.org/alpine/v${RELEASE}/releases/${ALPINE_ARCH}/alpine-minirootfs-$(alpine_patch)-${ALPINE_ARCH}.tar.gz"
      ;;
  esac
}

checksum_url() {
  case "$DISTRO" in
    ubuntu)
      printf '%s' "https://cdimage.ubuntu.com/ubuntu-base/releases/${RELEASE}/release/SHA256SUMS"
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
  if [ -n "${DISTRO:-}" ]; then
    if [ -z "${RELEASE:-}" ]; then
      RELEASE="$(default_release "$DISTRO")"
    fi
    release_supported "$DISTRO" "$RELEASE" ||
      die "Unsupported release '$RELEASE' for $DISTRO. Available: $(releases_for "$DISTRO")."
    return 0
  fi

  [ -t 0 ] || die "No distribution selected and stdin is not a terminal. Pass: ubuntu|debian|alpine [release]."

  while :; do
    printf '%sChoose a distribution to install:%s\n' "$C_BOLD" "$C_RESET"
    printf '  Ubuntu\n'
    printf '    1) Ubuntu 24.04 LTS    %s(glibc / apt, ~85 MB)%s\n' "$C_WHITE" "$C_RESET"
    printf '    2) Ubuntu 22.04 LTS    %s(glibc / apt, ~85 MB)%s\n' "$C_WHITE" "$C_RESET"
    printf '    3) Ubuntu 20.04 LTS    %s(glibc / apt, ~80 MB)%s\n' "$C_WHITE" "$C_RESET"
    printf '  Debian\n'
    printf '    4) Debian 13 Trixie    %s(glibc / apt, ~130 MB)%s\n' "$C_WHITE" "$C_RESET"
    printf '    5) Debian 12 Bookworm  %s(glibc / apt, ~130 MB)%s\n' "$C_WHITE" "$C_RESET"
    printf '    6) Debian 11 Bullseye  %s(glibc / apt, ~90 MB)%s\n' "$C_WHITE" "$C_RESET"
    printf '  Alpine\n'
    printf '    7) Alpine 3.25         %s(musl  / apk, ~11 MB)%s\n' "$C_WHITE" "$C_RESET"
    printf '    8) Alpine 3.24         %s(musl  / apk, ~11 MB)%s\n' "$C_WHITE" "$C_RESET"
    printf '    9) Alpine 3.23         %s(musl  / apk, ~11 MB)%s\n' "$C_WHITE" "$C_RESET"
    printf 'Choice [1-9] (default 1): '
    read -r answer || exit 1
    case "${answer:-1}" in
      1) DISTRO=ubuntu; RELEASE=24.04; return 0 ;;
      2) DISTRO=ubuntu; RELEASE=22.04; return 0 ;;
      3) DISTRO=ubuntu; RELEASE=20.04; return 0 ;;
      4) DISTRO=debian; RELEASE=13; return 0 ;;
      5) DISTRO=debian; RELEASE=12; return 0 ;;
      6) DISTRO=debian; RELEASE=11; return 0 ;;
      7) DISTRO=alpine; RELEASE=3.25; return 0 ;;
      8) DISTRO=alpine; RELEASE=3.24; return 0 ;;
      9) DISTRO=alpine; RELEASE=3.23; return 0 ;;
      *) warn "Invalid choice '$answer'." ;;
    esac
  done
}

detect_distro() {
  detected_distro=""
  detected_release=""
  version_id=""

  if [ -f "$ROOTFS_DIR/etc/alpine-release" ]; then
    detected_distro=alpine
    detected_release="$(cut -d. -f1,2 "$ROOTFS_DIR/etc/alpine-release" 2>/dev/null)"
  elif [ -f "$ROOTFS_DIR/etc/os-release" ]; then
    version_id="$(sed -n 's/^VERSION_ID=//p' "$ROOTFS_DIR/etc/os-release" | tr -d '"' | head -n 1)"
    case "$(sed -n 's/^ID=//p' "$ROOTFS_DIR/etc/os-release" | tr -d '"' | head -n 1)" in
      ubuntu) detected_distro=ubuntu; detected_release="$version_id" ;;
      debian) detected_distro=debian; detected_release="$version_id" ;;
      alpine)
        detected_distro=alpine
        detected_release="$(printf '%s' "$version_id" | cut -d. -f1,2)"
        ;;
    esac
  fi

  if [ -n "$detected_distro" ] && set_distro "$detected_distro"; then
    if [ -n "$detected_release" ] && release_supported "$DISTRO" "$detected_release"; then
      RELEASE="$detected_release"
    else
      RELEASE="$(default_release "$DISTRO")"
    fi
    return 0
  fi
  return 1
}

# ---------------------------------------------------------------------------
# Installation
# ---------------------------------------------------------------------------
filesystem_supports_colons() {
  probe="$ROOTFS_DIR/.devill-colon-probe:amd64"
  rm -f "$probe" 2>/dev/null
  if ( : > "$probe" ) 2>/dev/null; then
    rm -f "$probe" 2>/dev/null
    return 0
  fi
  rm -f "$probe" 2>/dev/null
  return 1
}

require_colon_support() {
  filesystem_supports_colons && return 0

  fs_type=""
  if command -v findmnt >/dev/null 2>&1; then
    fs_type="$(findmnt -n -o FSTYPE --target "$ROOTFS_DIR" 2>/dev/null || true)"
  fi
  if [ -n "$fs_type" ]; then
    where="this filesystem ($fs_type)"
  else
    where="this filesystem"
  fi

  die "$(printf '%s\n' \
    "$where cannot store filenames containing ':', which Ubuntu and Debian need for dpkg." \
    "Install into a native Linux filesystem instead, for example:" \
    "  cd ~" \
    "  git clone https://github.com/DevillNotDevil/freeroot.git freeroot" \
    "  cd freeroot" \
    "  bash root.sh $DISTRO $RELEASE")"
}

install_rootfs() {
  if [ "$DISTRO" != "alpine" ]; then
    require_colon_support
  fi

  if [ "$DISTRO" = "debian" ] && [ "$RELEASE" = "11" ]; then
    install_debian_bullseye
    return 0
  fi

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
    die "Failed to extract $name. A partial filesystem may remain; use a fresh folder before retrying."
  fi
  rm -f "$ARCHIVE"

  [ -d "$ROOTFS_DIR/etc" ] || die "The archive did not extract a usable root filesystem."
}

install_debian_bullseye() {
  command -v curl >/dev/null 2>&1 || die "Debian 11 requires curl to pull its root filesystem."

  say "Installing $(distro_label) root filesystem (Docker Hub)..."
  say "  registry-1.docker.io/library/debian:${DOCKER_IMAGE}"

  token="$(curl -fsSL --retry 3 "https://auth.docker.io/token?service=registry.docker.io&scope=repository:library/debian:pull" |
    sed -n 's/.*"token":"\([^"]*\)".*/\1/p')"
  [ -n "$token" ] || die "Could not get a Docker Hub token."

  index_json="$(curl -fsSL --retry 3 \
    -H "Authorization: Bearer $token" \
    -H "Accept: application/vnd.docker.distribution.manifest.list.v2+json, application/vnd.oci.image.index.v1+json" \
    "$DOCKER_REGISTRY/manifests/$DOCKER_IMAGE")" ||
    die "Could not download the Debian image index from Docker Hub."

  manifest_digest="$(printf '%s' "$index_json" | tr '}' '\n' |
    grep -F "\"architecture\":\"$DEBIAN_ARCH\"" |
    grep -o 'sha256:[a-f0-9]\{64\}' | head -n 1)"
  [ -n "$manifest_digest" ] ||
    die "Docker Hub has no Debian 11 image for $DEBIAN_ARCH."

  manifest_json="$(curl -fsSL --retry 3 \
    -H "Authorization: Bearer $token" \
    -H "Accept: application/vnd.oci.image.manifest.v1+json, application/vnd.docker.distribution.manifest.v2+json" \
    "$DOCKER_REGISTRY/manifests/$manifest_digest")" ||
    die "Could not download the Debian image manifest from Docker Hub."

  layer_digest="$(printf '%s' "$manifest_json" |
    grep -o '"layers":\[[^]]*\]' |
    grep -o 'sha256:[a-f0-9]\{64\}' | head -n 1)"
  [ -n "$layer_digest" ] || die "Could not find a rootfs layer in the Debian image."

  if ! fetch "$DOCKER_REGISTRY/blobs/$layer_digest" "$ARCHIVE" "$token"; then
    rm -f "$ARCHIVE"
    die "Download failed after $MAX_RETRIES attempts. Check your connection and try again."
  fi

  expected="${layer_digest#sha256:}"
  if ! actual="$(sha256_of "$ARCHIVE")"; then
    warn "No sha256 tool found; skipping verification."
  elif [ "$actual" != "$expected" ]; then
    rm -f "$ARCHIVE"
    die "Checksum mismatch for the Debian 11 layer (expected $expected, got $actual)."
  else
    good "Checksum verified."
  fi

  say "Extracting root filesystem (this can take a minute)..."
  if ! tar -xf "$ARCHIVE" -C "$ROOTFS_DIR"; then
    rm -f "$ARCHIVE"
    die "Failed to extract the Debian 11 root filesystem. A partial filesystem may remain; use a fresh folder before retrying."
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

# Refresh proot in an existing install when the bundled binary changed, so
# that environments created before this update pick up the fixed build.
sync_proot() {
  [ -n "$SCRIPT_DIR" ] || return 0
  [ -f "$SCRIPT_DIR/proot-$ARCH" ] || return 0
  [ -x "$PROOT_BIN" ] || return 0

  if command -v cmp >/dev/null 2>&1; then
    cmp -s "$SCRIPT_DIR/proot-$ARCH" "$PROOT_BIN" && return 0
  else
    [ "$(sha256_of "$SCRIPT_DIR/proot-$ARCH")" = "$(sha256_of "$PROOT_BIN")" ] && return 0
  fi

  if cp "$SCRIPT_DIR/proot-$ARCH" "$PROOT_BIN" 2>/dev/null; then
    chmod 755 "$PROOT_BIN" 2>/dev/null || true
    say "Updated proot binary from the repository."
  fi
}

setup_rootfs() {
  mkdir -p "$ROOTFS_DIR/root" "$ROOTFS_DIR/usr/local/bin"
  printf 'nameserver 1.1.1.1\nnameserver 1.0.0.1\n' > "$ROOTFS_DIR/etc/resolv.conf"
  printf '%s %s\n' "$DISTRO" "$RELEASE" > "$DISTRO_FILE"
  touch "$MARKER"
}

boot() {
  [ -x "$PROOT_BIN" ] || die "proot binary is missing: $PROOT_BIN"

  binds="-b /dev -b /sys -b /proc"
  if [ -e /etc/resolv.conf ]; then
    binds="$binds -b /etc/resolv.conf"
  fi

  # Do not leak the host environment into the guest: a host PATH without
  # /usr/sbin makes dpkg unable to find ldconfig/start-stop-daemon, and a
  # host HOME points at a directory that does not exist inside the rootfs.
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

  # proot runs /bin/sh when no command is given, ignoring $SHELL; ask for the
  # distro's interactive shell explicitly when it is present.  The test must
  # accept symlinks (e.g. Alpine's /bin/ash -> /bin/busybox) whose target
  # only resolves inside the rootfs.
  shell_bin="$SHELL"
  [ -e "$ROOTFS_DIR$shell_bin" ] || [ -L "$ROOTFS_DIR$shell_bin" ] || shell_bin=/bin/sh

  good "Starting $(distro_label) as fake root (uid 0). Type 'exit' to leave."
  # shellcheck disable=SC2086
  exec "$PROOT_BIN" --rootfs="$ROOTFS_DIR" -0 -w /root $binds --kill-on-exit "$shell_bin"
}

# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------
main() {
  case "${1:-}" in
    -h|--help) usage; exit 0 ;;
  esac

  DISTRO=""
  RELEASE=""
  REQUESTED_DISTRO=""
  REQUESTED_RELEASE=""

  if [ -n "${DEVIL_DISTRO:-}" ]; then
    set_distro "$DEVIL_DISTRO" || die "Unknown DEVIL_DISTRO '$DEVIL_DISTRO'. Use ubuntu, debian or alpine."
  elif [ -n "${1:-}" ]; then
    set_distro "$1" || die "Unknown distribution '$1'. Use ubuntu, debian or alpine."
  fi

  if [ -n "${DEVIL_VERSION:-}" ]; then
    RELEASE="$DEVIL_VERSION"
  elif [ -n "${2:-}" ]; then
    RELEASE="$2"
  fi

  if [ -n "$DISTRO" ]; then
    [ -n "$RELEASE" ] || RELEASE="$(default_release "$DISTRO")"
    release_supported "$DISTRO" "$RELEASE" ||
      die "Unsupported release '$RELEASE' for $DISTRO. Available: $(releases_for "$DISTRO")."
    REQUESTED_DISTRO="$DISTRO"
    REQUESTED_RELEASE="$RELEASE"
  fi

  detect_arch
  banner

  if [ -f "$MARKER" ]; then
    installed_distro=""
    installed_release=""
    read -r installed_distro installed_release < "$DISTRO_FILE" 2>/dev/null || true

    if [ -n "$installed_distro" ] && set_distro "$installed_distro"; then
      if [ -n "$installed_release" ] && release_supported "$DISTRO" "$installed_release"; then
        RELEASE="$installed_release"
      else
        detect_distro || RELEASE="$(default_release "$DISTRO")"
      fi
    else
      detect_distro || { DISTRO=ubuntu; RELEASE=24.04; }
    fi

    printf '%s %s\n' "$DISTRO" "$RELEASE" > "$DISTRO_FILE"

    if [ -n "$REQUESTED_DISTRO" ] &&
       { [ "$REQUESTED_DISTRO" != "$DISTRO" ] || [ "$REQUESTED_RELEASE" != "$RELEASE" ]; }; then
      warn "This folder already contains $(distro_label); booting it instead."
      warn "Use a fresh folder to install $REQUESTED_DISTRO $REQUESTED_RELEASE."
    fi

    [ -x "$PROOT_BIN" ] || install_proot
    sync_proot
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
