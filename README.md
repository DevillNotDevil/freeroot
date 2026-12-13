# Devill's Free Root

Fake root (uid 0) on any Linux machine or Android/Termux device, powered by
[proot](https://proot-me.github.io/). Pick **Ubuntu**, **Debian** or **Alpine**
from a menu, and the installer drops a minimal root filesystem into the current
folder and boots you into it as `root`.

No real root, no bootloader unlock, no risk to your host system. Inside the
environment you can use `apt`/`apk`, run services, install packages, and do
everything a normal root user can do within a proot sandbox.

Inspired by [foxytouxxx/freeroot](https://github.com/foxytouxxx/freeroot).

---

## Requirements

| Requirement | Details |
|---|---|
| OS | Linux (any distro) or Android with [Termux](https://termux.dev) |
| CPU | `x86_64` (amd64) or `aarch64` (arm64) |
| Shell | `bash` |
| Tools | `curl` **or** `wget`, plus `tar` |
| Network | Internet connection (rootfs is downloaded) |
| Storage | ~11 MB (Alpine), ~85 MB (Ubuntu), ~130 MB (Debian) |

You do **not** need root privileges on the host.

---

## Quick start

The root filesystem is installed into the **current directory**, so use a
dedicated folder:

```sh
git clone https://github.com/DevillNotDevil/devills-free-root.git devill-root
cd devill-root
bash devill.sh
```

You will get a menu:

```
Choose a distribution to install:
  1) Ubuntu 22.04 LTS    (glibc / apt, ~85 MB)
  2) Debian 12 Bookworm  (glibc / apt, ~130 MB)
  3) Alpine 3.25         (musl  / apk, ~11 MB)
Choice [1-3] (default 1):
```

After the download finishes, you are dropped into a shell where `id` reports
`uid=0(root)`. Leave the environment with:

```sh
exit
```

To enter the same environment again later, just run the script from the same
folder:

```sh
bash devill.sh
```

---

## Non-interactive use

Skip the menu entirely:

```sh
bash devill.sh ubuntu
bash devill.sh debian
bash devill.sh alpine
```

Or use the non-interactive wrapper (defaults to Ubuntu, like the original
freeroot):

```sh
bash noninteractive.sh
bash noninteractive.sh alpine
DEVIL_DISTRO=debian bash noninteractive.sh
```

`DEVIL_DISTRO` always takes precedence over the positional argument.

---

## Install several distros side by side

Each environment lives in its own folder. Clone/copy the repo once per distro:

```sh
git clone https://github.com/DevillNotDevil/devills-free-root.git ubuntu-root
cd ubuntu-root && bash devill.sh ubuntu

git clone https://github.com/DevillNotDevil/devills-free-root.git debian-root
cd ../debian-root && bash devill.sh debian
```

---

## What is installed

| Distro | Release | libc | Package manager | Rootfs source |
|---|---|---|---|---|
| Ubuntu | 22.04.5 LTS | glibc | `apt` | Canonical `ubuntu-base` |
| Debian | 12 (Bookworm) | glibc | `apt` | `debuerreotype/docker-debian-artifacts` |
| Alpine | 3.25.0 | musl | `apk` | Alpine `minirootfs` |

The layout inside the install folder is the root filesystem itself
(`/etc`, `/usr`, `/bin`, ...) plus:

- `.installed` – marks a completed installation
- `.distro` – remembers which distro was installed
- `usr/local/bin/proot` – the proot binary used to boot the environment

Re-running the script detects these files and simply boots the existing
environment; it does not re-download anything.

---

## How the fake root works

The launcher runs:

```sh
proot --rootfs="$PWD" -0 -w /root \
  -b /dev -b /sys -b /proc -b /etc/resolv.conf --kill-on-exit
```

- `--rootfs` makes the installed filesystem appear as `/`.
- `-0` tells proot to present the current user as **uid 0 / root**.
- `-b /dev -b /sys -b /proc` expose the kernel filesystems.
- `-b /etc/resolv.conf` reuses the host DNS configuration so networking works.
- `--kill-on-exit` cleans up child processes when you leave.

This is `ptrace`-based user-space emulation. It is **not** a real root shell:

- You cannot mount filesystems, load kernel modules, or change host settings.
- Processes still run as your unprivileged host user underneath.
- Some software that needs real kernel capabilities will not work.

Use it for learning, development, package experiments, and tools that merely
want to *think* they are root.

---

## Updating / uninstalling

Updating a distro in place is not supported (root filesystems are not
transactional). Create a new folder for a newer release.

To remove an environment, delete its folder:

```sh
rm -rf ~/devill-root
```

Nothing is installed outside that folder.

---

## Troubleshooting

**"Unsupported CPU architecture"** – only `x86_64` and `aarch64` proot binaries
are bundled.

**Download fails** – the installer retries 50 times. Check your connection, or
set a mirror through `DEVIL_PROOT_URL_BASE` for the proot binary. Rootfs URLs
are defined in `rootfs_url()` if you need to point to a mirror.

**`Operation not permitted` from proot** – some hardened kernels disable
`ptrace`. Try a normal Linux user account or a Termux install.

**No DNS inside the environment** – the installer writes Cloudflare DNS into
`etc/resolv.conf`. If you moved the folder, re-run `devill.sh` once so the file
is refreshed.

---

## Credits

- [foxytouxxx/freeroot](https://github.com/foxytouxxx/freeroot) – original
  concept and the prebuilt proot binaries (proot build credited there to
  [dxomg](https://github.com/dxomg)).
- [proot-me/proot](https://github.com/proot-me/proot) – proot, GPL-2.0.
- Canonical, Debian and Alpine – the root filesystem images.

See [NOTICE](NOTICE) for details.

## License

The scripts in this repository are released under the MIT License.
See [LICENSE](LICENSE).

---

**Note:** This project is intended for educational and experimental use. Use it
responsibly and at your own risk.
