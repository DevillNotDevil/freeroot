# Devill's Free Root

[![License: PolyForm Noncommercial 1.0.0](https://img.shields.io/badge/License-PolyForm_Noncommercial_1.0.0-blue.svg)](LICENSE)

A fake root (uid 0) that runs on any Linux machine, or on an Android phone with
[Termux](https://termux.dev). Under the hood it's
[proot](https://proot-me.github.io/).

The idea is simple. You pick a distro (Ubuntu, Debian or Alpine, three releases
of each), the installer unpacks a small root filesystem into whatever folder
you're standing in, and then drops you into a shell as `root`.

Good news: you don't need real root. You don't need to unlock a bootloader. And
nothing here can hurt your host system. Once you're inside, `apt` and `apk`
just work. Install packages, start services, poke around the way you would on a
normal root account, as far as proot can take you.

The inspiration for all this was
[foxytouxxx/freeroot](https://github.com/foxytouxxx/freeroot).

Three scripts do the actual work:

| Script | What it does |
|---|---|
| `root.sh` | Installs an environment, and launches it again later (menu or command line) |
| `noninteractive.sh` | The same thing without the menu, for scripts and automation |
| `suroot.sh` | Drops you into an environment you already installed, fast |

---

## What you'll need

| Thing | Details |
|---|---|
| OS | Linux (any distro), or Android with [Termux](https://termux.dev) |
| CPU | `x86_64` (amd64) or `aarch64` (arm64) |
| Shell | `bash` |
| Tools | `curl` or `wget`, plus `tar` |
| Network | An internet connection, because the rootfs comes over the wire |
| Storage | Roughly 11 MB for Alpine, 80-90 MB for Ubuntu, 90-130 MB for Debian |

One thing worth knowing up front: Ubuntu and Debian keep their package metadata
in files named things like `libc6:amd64.list`, so they need a native Linux
filesystem (ext4, btrfs, xfs, that sort of thing). NTFS and exFAT don't allow a
`:` in filenames, so a drive mounted under `/mnt` usually won't work. The
installer checks for this and stops before downloading anything.

And no, you don't need root on the host either.

---

## Quick start

The root filesystem lands in the folder you run the script from, so pick a
dedicated one on a native Linux filesystem. Your home directory is a fine
choice:

```sh
git clone https://github.com/DevillNotDevil/freeroot.git freeroot
cd freeroot
bash root.sh
```

You'll get a menu:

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

When the download finishes you're sitting in a shell where `id` says
`uid=0(root)`. Type `exit` to leave.

To come back later, run the script again from the same folder:

```sh
bash root.sh
```

Or skip the menu, the checks and the waiting entirely:

```sh
bash suroot.sh
```

---

## Getting back in fast with suroot.sh

Once an environment is installed, `suroot.sh` is the quickest door back in.
Think of it as `su` for the fake-root sandbox:

```sh
bash suroot.sh                  # interactive root shell
bash suroot.sh id -u            # run one command as root
bash suroot.sh sh -c 'apt update'
```

Run it from the install folder, or point it elsewhere:

```sh
DEVIL_ROOT=~/freeroot bash suroot.sh
```

If there's nothing installed yet, it simply refuses and exits. Run `bash root.sh`
first.

---

## Skipping the menu

If you already know what you want, name the distro (and optionally the release)
and the menu never appears:

```sh
bash root.sh ubuntu
bash root.sh ubuntu 22.04
bash root.sh debian 12
bash root.sh alpine 3.24
```

Leave off the release and you get the newest supported one:

| Distro | Default release |
|---|---|
| Ubuntu | 24.04 LTS |
| Debian | 13 (Trixie) |
| Alpine | 3.25 |

The non-interactive wrapper behaves the same and defaults to Ubuntu 24.04:

```sh
bash noninteractive.sh
bash noninteractive.sh debian 11
DEVIL_DISTRO=alpine DEVIL_VERSION=3.23 bash noninteractive.sh
```

Set both `DEVIL_DISTRO` and `DEVIL_VERSION` and they win over any positional
arguments. `bash root.sh --help` prints the full usage text.

---

## Running several distros side by side

Each environment lives in its own folder, so clone the repo once per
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
| Alpine | 3.25.0 | n/a | musl | `apk` | Alpine `minirootfs` |
| Alpine | 3.24.4 | n/a | musl | `apk` | Alpine `minirootfs` |
| Alpine | 3.23.8 | n/a | musl | `apk` | Alpine `minirootfs` |

The install folder *is* the root filesystem. It holds `/etc`, `/usr`, `/bin` and
so on, plus a few files of its own:

- `.installed` marks a finished installation
- `.distro` records which distro and release you installed
- `usr/local/bin/proot` is the binary that boots the whole thing

Run the script a second time and it notices those files, then boots what's
already there instead of downloading again.

---

## How the fake root works

The launcher ends up running this:

```sh
proot --rootfs="$PWD" -0 -w /root \
  -b /dev -b /sys -b /proc -b /etc/resolv.conf --kill-on-exit /bin/bash
```

A quick tour:

- `--rootfs` makes the installed filesystem show up as `/`
- `-0` presents you as uid 0 (root)
- `-b /dev -b /sys -b /proc` lets the kernel filesystems through
- `-b /etc/resolv.conf` reuses the host's DNS settings, so networking works
- `--kill-on-exit` cleans up leftover children when you leave

Right before booting, the launcher scrubs the host environment out of the guest.
It sets `HOME=/root`, builds a full `PATH` (with `/usr/sbin` and `/sbin` in it),
and sets `SHELL` to match the distro, so `dpkg`, `apt` and friends can find
their helpers. It ships proot **v5.5.0**, and that version's correct `access()`
handling is what lets `apt` read its GPG keyrings inside the sandbox.

Worth repeating: this is `ptrace`-based user-space emulation, not a real root
shell. You can't mount filesystems or load kernel modules. Your processes still
run as your ordinary unprivileged user underneath. Anything that genuinely
needs kernel capabilities won't work.

That's fine for learning, development, trying packages out, and tools that just
want to *believe* they're root.

---

## Updating and uninstalling

There's no upgrading a release in place, since root filesystems aren't
transactional. Want a different release? Make a new folder for it.

To get rid of an environment, delete the folder:

```sh
rm -rf ~/freeroot
```

Nothing gets installed anywhere else, so that's the entire cleanup.

---

## Troubleshooting

**"Unsupported release"** means `bash root.sh --help` will show you what's
accepted. Ubuntu takes `24.04`, `22.04` and `20.04`; Debian takes `13`, `12` and
`11`; Alpine takes `3.25`, `3.24` and `3.23`.

**"Unsupported CPU architecture"** means you're not on `x86_64` or `aarch64`.
Those are the only proot binaries bundled.

**Installer stops with "cannot store filenames containing ':'"** means the
filesystem won't allow `:` in names, which almost always means NTFS or exFAT
under `/mnt`. Ubuntu and Debian need those names for dpkg. Install on a native
Linux filesystem instead:

```sh
cd ~
git clone https://github.com/DevillNotDevil/freeroot.git freeroot
cd freeroot
bash root.sh
```

**`tar: ... Cannot open: Invalid argument`** is the same filesystem problem,
just surfacing during extraction. Delete the half-extracted folder and try
again somewhere native.

**A download fails** after all the retries (the installer tries 50 times): check
your connection, or point `DEVIL_PROOT_URL_BASE` at a mirror for the proot
binary. Need a mirror for the rootfs too? The URLs live in `rootfs_url()`.

**Debian 11 won't download** because it comes from Docker Hub
(`debian:bullseye-slim`), and anonymous pulls are rate-limited per IP. Wait a
while, or switch networks if you've run into the cap.

**`Operation not permitted` from proot** usually means a hardened kernel with
`ptrace` turned off. Try a normal user account, or a Termux install.

**`apt update` fails with `NO_PUBKEY`, or `add-apt-repository: not found`** is
almost always an environment installed with an older proot. Launch it once with
the current script and the launcher refreshes the bundled proot for you (you'll
see `Updated proot binary from the repository.`). If your copy of the repo is
old, pull the latest first:

```sh
git -C ~/freeroot pull
cd ~/freeroot
bash root.sh
```

**No DNS inside the environment**: the installer writes Cloudflare DNS into
`etc/resolv.conf`. Moved the folder? Run `root.sh` once more to refresh it.

---

## Credits

- [foxytouxxx/freeroot](https://github.com/foxytouxxx/freeroot) for the original
  idea
- [proot-me/proot](https://github.com/proot-me/proot) for proot v5.5.0 (GPL-2.0)
- [upleung/proot-releases](https://github.com/upleung/proot-releases), a
  community pipeline that rebuilt the v5.5.0 aarch64 static binary from the same
  upstream source and release steps
- Canonical, Debian and Alpine for the root filesystem images
- Docker Hub `library/debian` for the Debian 11 minimal rootfs

The full attribution details are in [NOTICE](NOTICE).

## License

The scripts and docs here are licensed under the
[PolyForm Noncommercial License 1.0.0](LICENSE). Use them, change them and share
them for any noncommercial purpose: personal projects, hobbies, learning,
research, schools, charities and the like. Using them to make money is off the
table unless you fall under one of the extra permissions below or get my permission first.

There are a few extra permissions so the small folks don't get caught up in this
(full details in [ADDITIONAL-PERMISSIONS.md](ADDITIONAL-PERMISSIONS.md)):

- **Creators and teachers:** videos, streams, articles, courses and the like
  that feature this project are fine, even if they earn money. Just don't sell
  or bundle copies of the software itself.
- **Solo devs and tiny businesses:** free commercial use if you have fewer than
  5 people and make under $10,000 USD a year, as long as you aren't reselling
  the software or charging for access to it.
- **Companies kicking the tires:** 30 days of internal evaluation, then you'll
  need a commercial license.

If you pass a copy on, include the license (or its URL), the
[NOTICE](NOTICE) file and the additional permissions file, since that's where
the required copyright line lives.

Heads up that this is a source-available license, not an OSI-approved open
source one.

A couple of things aren't covered by that license, though:

- **proot**, the binary this project ships, is its own program under the GPL-2.0.
  You can find its source at [proot-me/proot](https://github.com/proot-me/proot).
- **The root filesystems** (Ubuntu, Debian, Alpine) get downloaded when you
  install, and every package inside keeps its own license.

---

**Heads up:** this project is meant for learning and experimenting. Use it
responsibly, and at your own risk.
