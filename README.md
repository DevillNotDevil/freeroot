# Devill's Free Root

Fake root (uid 0) on any Linux machine or Android phone running Termux, built on
[proot](https://proot-me.github.io/). You pick Ubuntu, Debian or Alpine (three
releases of each), and the installer unpacks a small root filesystem into your
current folder and drops you into it as `root`.

You don't need real root, you don't need to unlock a bootloader, and nothing
here can wreck your host system. Inside the sandbox you can use `apt` or `apk`,
install packages, run services, and generally do what a root user would do,
within the limits of proot.

Inspired by [foxytouxxx/freeroot](https://github.com/foxytouxxx/freeroot).

The repo has three scripts:

| Script | What it does |
|---|---|
| `root.sh` | Installs an environment and launches it later (menu or command line) |
| `noninteractive.sh` | Same thing without the menu, for scripts and automation |
| `suroot.sh` | Gets you a root shell fast in an environment you've already installed |

---

## What you'll need

| Requirement | Details |
|---|---|
| OS | Linux (any distro) or Android with [Termux](https://termux.dev) |
| CPU | `x86_64` (amd64) or `aarch64` (arm64) |
| Shell | `bash` |
| Tools | `curl` or `wget`, plus `tar` |
| Network | An internet connection, since the rootfs gets downloaded |
| Storage | About 11 MB (Alpine), 80-90 MB (Ubuntu), 90-130 MB (Debian) |

> **A note on filesystems:** Ubuntu and Debian keep their package metadata in
> files with names like `libc6:amd64.list`, so they have to be installed on a
> native Linux filesystem (ext4, btrfs, xfs and so on). NTFS and exFAT mounts
> (including a lot of drives under `/mnt`) don't allow `:` in filenames, and the
> installer will stop before downloading anything if it detects that.

You don't need root on the host either.

---

## Quick start

The root filesystem gets installed into whatever folder you're in, so make a
dedicated one on a native Linux filesystem. Your home directory is a good place:

```sh
git clone https://github.com/DevillNotDevil/freeroot.git freeroot
cd freeroot
bash root.sh
```

You'll see a menu like this:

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

Once the download finishes, you land in a shell where `id` says
`uid=0(root)`. To leave, type:

```sh
exit
```

To get back in later, run the script again from the same folder:

```sh
bash root.sh
```

Or use the instant-root launcher, which skips the menu, the checks and the
downloads:

```sh
bash suroot.sh
```

---

## Getting back in fast with suroot.sh

After you've installed an environment, `suroot.sh` is the quickest way in. Think
of it as `su` for the fake-root sandbox:

```sh
bash suroot.sh                  # interactive root shell
bash suroot.sh id -u            # run one command as root
bash suroot.sh sh -c 'apt update'
```

Run it from the install folder, or point it at an environment somewhere else:

```sh
DEVIL_ROOT=~/freeroot bash suroot.sh
```

If nothing is installed yet, it just refuses and exits, so run `bash root.sh`
first.

---

## Skipping the menu

If you already know what you want, name the distro (and the release, if you
care) and the menu never shows up:

```sh
bash root.sh ubuntu
bash root.sh ubuntu 22.04
bash root.sh debian 12
bash root.sh alpine 3.24
```

Leave out the release and you get the newest supported one:

| Distro | Default release |
|---|---|
| Ubuntu | 24.04 LTS |
| Debian | 13 (Trixie) |
| Alpine | 3.25 |

The non-interactive wrapper works the same way and defaults to Ubuntu 24.04:

```sh
bash noninteractive.sh
bash noninteractive.sh debian 11
DEVIL_DISTRO=alpine DEVIL_VERSION=3.23 bash noninteractive.sh
```

If you set `DEVIL_DISTRO` and `DEVIL_VERSION`, they win over any positional
arguments. Run `bash root.sh --help` to see the full usage text.

---

## Running several distros side by side

Every environment lives in its own folder, so clone the repo once per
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

The install folder *is* the root filesystem (`/etc`, `/usr`, `/bin` and so on),
with a few extra files mixed in:

- `.installed` marks a finished installation
- `.distro` records which distro and release you installed
- `usr/local/bin/proot` is the proot binary that boots everything

When you re-run the script, it spots these files and just boots the existing
environment. It won't download anything again.

---

## How the fake root works

Under the hood, the launcher runs this:

```sh
proot --rootfs="$PWD" -0 -w /root \
  -b /dev -b /sys -b /proc -b /etc/resolv.conf --kill-on-exit /bin/bash
```

Here's what each piece does:

- `--rootfs` makes the installed filesystem show up as `/`.
- `-0` tells proot to present your user as uid 0 (root).
- `-b /dev -b /sys -b /proc` exposes the kernel filesystems inside.
- `-b /etc/resolv.conf` reuses your host's DNS settings so networking works.
- `--kill-on-exit` cleans up any leftover child processes when you leave.

Before it boots, the launcher also scrubs your host environment out of the
guest. It sets `HOME=/root`, builds a full `PATH` (including `/usr/sbin` and
`/sbin`), and sets `SHELL` to match the distro, so that `dpkg`, `apt` and
friends can find their helpers. It uses proot **v5.5.0**, whose correct
`access()` handling is what lets `apt` read its GPG keyrings inside the sandbox.

Keep in mind that this is `ptrace`-based user-space emulation, not a real root
shell:

- You can't mount filesystems, load kernel modules, or change host settings.
- Your processes still run as your regular unprivileged user underneath.
- Anything that needs real kernel capabilities won't work.

It's a good fit for learning, development, trying out packages, and tools that
just want to *believe* they're root.

---

## Updating and uninstalling

There's no in-place upgrade between releases, because root filesystems aren't
transactional. If you want a different release, make a new folder for it.

To remove an environment, delete its folder:

```sh
rm -rf ~/freeroot
```

Nothing gets installed anywhere else, so that's the whole cleanup.

---

## Troubleshooting

**"Unsupported release"**: Run `bash root.sh --help` to see what's accepted.
Ubuntu takes `24.04`, `22.04` and `20.04`; Debian takes `13`, `12` and `11`;
Alpine takes `3.25`, `3.24` and `3.23`.

**"Unsupported CPU architecture"**: Only `x86_64` and `aarch64` proot binaries
are bundled, so other CPUs won't work.

**Installer stops with "cannot store filenames containing ':'"**: You're on a
filesystem that doesn't allow `:` in names, usually NTFS or exFAT under `/mnt`.
Ubuntu and Debian need those names for dpkg, so install on a native Linux
filesystem instead:

```sh
cd ~
git clone https://github.com/DevillNotDevil/freeroot.git freeroot
cd freeroot
bash root.sh
```

**`tar: ... Cannot open: Invalid argument`**: Same filesystem problem, just
showing up during extraction. Delete the half-extracted folder and try again on
a native Linux filesystem, as above.

**Download fails**: The installer already retries 50 times. Check your
connection, or point `DEVIL_PROOT_URL_BASE` at a mirror for the proot binary. If
you need a mirror for the rootfs itself, the URLs live in `rootfs_url()`.

**Debian 11 download fails**: Debian 11 comes from Docker Hub
(`debian:bullseye-slim`), and anonymous pulls are rate-limited per IP. Wait a
while, or switch networks if you've hit the limit.

**`Operation not permitted` from proot**: Some hardened kernels turn off
`ptrace`. Try a normal Linux user account or a Termux install.

**`apt update` fails with `NO_PUBKEY` / `add-apt-repository: not found`**: This
usually means the environment was installed with an older proot. Launch it once
with the current script and the launcher will refresh the bundled proot binary
for you (you'll see `Updated proot binary from the repository.`). If your copy
of the repo is old, pull the latest first:

```sh
git -C ~/freeroot pull
cd ~/freeroot
bash root.sh
```

**No DNS inside the environment**: The installer writes Cloudflare DNS into
`etc/resolv.conf`. If you moved the folder, run `root.sh` once more to refresh
that file.

---

## Credits

- [foxytouxxx/freeroot](https://github.com/foxytouxxx/freeroot) for the
  original idea.
- [proot-me/proot](https://github.com/proot-me/proot) for proot v5.5.0
  (GPL-2.0).
- [upleung/proot-releases](https://github.com/upleung/proot-releases), a
  community pipeline that rebuilt the v5.5.0 aarch64 static binary from the same
  upstream source and release steps.
- Canonical, Debian and Alpine for the root filesystem images.
- Docker Hub `library/debian` for the Debian 11 minimal rootfs.

See [NOTICE](NOTICE) for details.

## License

The scripts in this repository are released under the MIT License. See
[LICENSE](LICENSE).

---

**Heads up:** This project is meant for learning and experimenting. Use it
responsibly and at your own risk.
