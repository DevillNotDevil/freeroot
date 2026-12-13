# Devill's Free Root

Fake root (uid 0) on any Linux machine or Android/Termux device, powered by
[proot](https://proot-me.github.io/). Pick **Ubuntu**, **Debian** or **Alpine**
— three releases each — and the installer drops a minimal root filesystem into
the current folder and boots you into it as `root`.

No real root, no bootloader unlock, no risk to your host system. Inside the
environment you can use `apt`/`apk`, run services, install packages, and do
everything a normal root user can do within a proot sandbox.

Inspired by [foxytouxxx/freeroot](https://github.com/foxytouxxx/freeroot).

| Script | Purpose |
|---|---|
| `root.sh` | Installer and normal launcher (menu + CLI) |
| `noninteractive.sh` | No-menu wrapper for scripts and automation |
| `suroot.sh` | Instant root shell in an already-installed environment |

---

## Requirements

| Requirement | Details |
|---|---|
| OS | Linux (any distro) or Android with [Termux](https://termux.dev) |
| CPU | `x86_64` (amd64) or `aarch64` (arm64) |
| Shell | `bash` |
| Tools | `curl` **or** `wget`, plus `tar` |
| Network | Internet connection (rootfs is downloaded) |
| Storage | ~11 MB (Alpine), ~80–90 MB (Ubuntu), ~90–130 MB (Debian) |

> **Filesystem:** Ubuntu and Debian store package metadata in files named like
> `libc6:amd64.list`, so install them on a native Linux filesystem (ext4,
> btrfs, xfs, ...). NTFS/exFAT mounts — including many drives under `/mnt` —
> reject `:` and the installer will stop before downloading.

You do **not** need root privileges on the host.

---

## Quick start

The root filesystem is installed into the **current directory**, so use a
dedicated folder on a native Linux filesystem (your home directory is ideal):

```sh
git clone https://github.com/DevillNotDevil/freeroot.git freeroot
cd freeroot
bash root.sh
```

You will get a menu:

```
Choose a distribution to install:
  Ubuntu
    1) Ubuntu 24.04 LTS    (glibc / apt, ~85 MB)
    2) Ubuntu 22.04 LTS    (glibc / apt, ~85 MB)
    3) Ubuntu 20.04 LTS    (glibc / apt, ~80 MB)
  Debian
    4) Debian 13 Trixie    (glibc / apt, ~130 MB)
    5) Debian 12 Bookworm  (glibc / apt, ~130 MB)
    6) Debian 11 Bullseye  (glibc / apt, ~90 MB)
  Alpine
    7) Alpine 3.25         (musl  / apk, ~11 MB)
    8) Alpine 3.24         (musl  / apk, ~11 MB)
    9) Alpine 3.23         (musl  / apk, ~11 MB)
Choice [1-9] (default 1):
```

After the download finishes, you are dropped into a shell where `id` reports
`uid=0(root)`. Leave the environment with:

```sh
exit
```

To enter the same environment again later, just run the script from the same
folder:

```sh
bash root.sh
```

Or jump straight in with the instant-root launcher (no menu, no checks, no
downloads):

```sh
bash suroot.sh
```

---

## Instant root with suroot.sh

Once an environment is installed, `suroot.sh` is the fastest way back in — it
behaves like `su` for the fake-root sandbox:

```sh
bash suroot.sh                  # interactive root shell
bash suroot.sh id -u            # run a single command as root
bash suroot.sh sh -c 'apt update'
```

Run it from the install folder, or point at an environment elsewhere:

```sh
DEVIL_ROOT=~/freeroot bash suroot.sh
```

It refuses to do anything if no environment is installed, so run
`bash root.sh` first.

---

## Non-interactive use

Skip the menu entirely by naming the distro and, optionally, the release:

```sh
bash root.sh ubuntu
bash root.sh ubuntu 22.04
bash root.sh debian 12
bash root.sh alpine 3.24
```

If the release is omitted, the newest supported one is used:

| Distro | Default release |
|---|---|
| Ubuntu | 24.04 LTS |
| Debian | 13 (Trixie) |
| Alpine | 3.25 |

The non-interactive wrapper does the same (defaults to Ubuntu 24.04):

```sh
bash noninteractive.sh
bash noninteractive.sh debian 11
DEVIL_DISTRO=alpine DEVIL_VERSION=3.23 bash noninteractive.sh
```

`DEVIL_DISTRO` and `DEVIL_VERSION` take precedence over positional arguments.
Run `bash root.sh --help` for the full usage text.

---

## Install several distros side by side

Each environment lives in its own folder. Clone/copy the repo once per
environment:

```sh
git clone https://github.com/DevillNotDevil/freeroot.git ubuntu-2204
cd ubuntu-2204 && bash root.sh ubuntu 22.04

git clone https://github.com/DevillNotDevil/freeroot.git debian-12
cd ../debian-12 && bash root.sh debian 12

git clone https://github.com/DevillNotDevil/freeroot.git alpine-324
cd ../alpine-324 && bash root.sh alpine 3.24
```

---

## Supported releases

| Distro | Release | Codename | libc | Package manager | Rootfs source |
|---|---|---|---|---|---|
| Ubuntu | 24.04.5 LTS | Noble Numbat | glibc | `apt` | Canonical `ubuntu-base` |
| Ubuntu | 22.04.5 LTS | Jammy Jellyfish | glibc | `apt` | Canonical `ubuntu-base` |
| Ubuntu | 20.04.5 LTS | Focal Fossa | glibc | `apt` | Canonical `ubuntu-base` |
| Debian | 13 | Trixie | glibc | `apt` | `debuerreotype` OCI rootfs |
| Debian | 12 | Bookworm | glibc | `apt` | `debuerreotype` OCI rootfs |
| Debian | 11 | Bullseye | glibc | `apt` | Docker Hub `debian:bullseye-slim` |
| Alpine | 3.25.0 | — | musl | `apk` | Alpine `minirootfs` |
| Alpine | 3.24.4 | — | musl | `apk` | Alpine `minirootfs` |
| Alpine | 3.23.8 | — | musl | `apk` | Alpine `minirootfs` |

The layout inside the install folder is the root filesystem itself
(`/etc`, `/usr`, `/bin`, ...) plus:

- `.installed` – marks a completed installation
- `.distro` – remembers which distro and release were installed
- `usr/local/bin/proot` – the proot binary used to boot the environment

Re-running the script detects these files and simply boots the existing
environment; it does not re-download anything.

---

## How the fake root works

The launcher runs:

```sh
proot --rootfs="$PWD" -0 -w /root \
  -b /dev -b /sys -b /proc -b /etc/resolv.conf --kill-on-exit /bin/bash
```

- `--rootfs` makes the installed filesystem appear as `/`.
- `-0` tells proot to present the current user as **uid 0 / root**.
- `-b /dev -b /sys -b /proc` expose the kernel filesystems.
- `-b /etc/resolv.conf` reuses the host DNS configuration so networking works.
- `--kill-on-exit` cleans up child processes when you leave.

Before booting, the launcher also clears the host environment from the guest
(`HOME=/root`, a complete `PATH` including `/usr/sbin` and `/sbin`, `SHELL`
matching the distribution) so that `dpkg`, `apt` and similar tools find their
helpers. It boots proot **v5.5.0**, whose correct `access()` translation is what
lets `apt` read its GPG keyrings inside the sandbox.

This is `ptrace`-based user-space emulation. It is **not** a real root shell:

- You cannot mount filesystems, load kernel modules, or change host settings.
- Processes still run as your unprivileged host user underneath.
- Some software that needs real kernel capabilities will not work.

Use it for learning, development, package experiments, and tools that merely
want to *think* they are root.

---

## Updating / uninstalling

Upgrading a release in place is not supported (root filesystems are not
transactional). Create a new folder for a different release.

To remove an environment, delete its folder:

```sh
rm -rf ~/freeroot
```

Nothing is installed outside that folder.

---

## Troubleshooting

**"Unsupported release"** – check `bash root.sh --help` for the accepted
releases: Ubuntu `24.04`, `22.04`, `20.04`; Debian `13`, `12`, `11`; Alpine
`3.25`, `3.24`, `3.23`.

**"Unsupported CPU architecture"** – only `x86_64` and `aarch64` proot binaries
are bundled.

**Installer stops with "cannot store filenames containing ':'"** – you are on a
filesystem that rejects `:` (typically NTFS/exFAT under `/mnt`). Ubuntu and
Debian need those names for dpkg. Install into a native Linux filesystem:

```sh
cd ~
git clone https://github.com/DevillNotDevil/freeroot.git freeroot
cd freeroot
bash root.sh
```

**`tar: ... Cannot open: Invalid argument`** – the same filesystem issue
appeared during extraction. Remove the partially extracted folder and retry on
a native Linux filesystem, as above.

**Download fails** – the installer retries 50 times. Check your connection, or
set a mirror through `DEVIL_PROOT_URL_BASE` for the proot binary. Rootfs URLs
are defined in `rootfs_url()` if you need to point to a mirror.

**Debian 11 download fails** – Debian 11 is pulled from Docker Hub
(`debian:bullseye-slim`). Anonymous pulls are rate-limited per IP; wait a
while or use a different network if you hit the limit.

**`Operation not permitted` from proot** – some hardened kernels disable
`ptrace`. Try a normal Linux user account or a Termux install.

**`apt update` fails with `NO_PUBKEY` / `add-apt-repository: not found`** – an
existing installation made with an older proot. Launch it once with the current
script; the launcher refreshes the bundled proot binary automatically (you will
see `Updated proot binary from the repository.`). If you installed with an old
copy, pull the latest repository first:

```sh
git -C ~/freeroot pull
cd ~/freeroot
bash root.sh
```

**No DNS inside the environment** – the installer writes Cloudflare DNS into
`etc/resolv.conf`. If you moved the folder, re-run `root.sh` once so the file
is refreshed.

---

## Credits

- [foxytouxxx/freeroot](https://github.com/foxytouxxx/freeroot) – original
  concept.
- [proot-me/proot](https://github.com/proot-me/proot) – proot v5.5.0, GPL-2.0.
- [upleung/proot-releases](https://github.com/upleung/proot-releases) –
  community pipeline that rebuilt the v5.5.0 aarch64 static binary from the
  same upstream source and release steps.
- Canonical, Debian and Alpine – the root filesystem images.
- Docker Hub `library/debian` – Debian 11 minimal rootfs.

See [NOTICE](NOTICE) for details.

## License

The scripts in this repository are released under the MIT License.
See [LICENSE](LICENSE).

---

**Note:** This project is intended for educational and experimental use. Use it
responsibly and at your own risk.
