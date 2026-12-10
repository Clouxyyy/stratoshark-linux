# Stratoshark for Linux

[![build](https://github.com/Clouxyyy/stratoshark-linux/actions/workflows/build.yml/badge.svg)](https://github.com/Clouxyyy/stratoshark-linux/actions/workflows/build.yml)

> Unofficial community build of [Stratoshark](https://stratoshark.org/) for
> Arch-based Linux distributions.

Stratoshark is a sibling application of [Wireshark](https://www.wireshark.org/)
for analyzing **system calls and log messages** (instead of network packets).
Upstream ships installers for Windows and macOS only; on Linux you have to build
it yourself. This repository automates that build and packages it properly.

> **Not affiliated with the Wireshark Foundation.** This is an unofficial,
> community-maintained build. All credit for Stratoshark goes to the Wireshark
> Foundation and the Sysdig / Falco project. See [License](#license).

## Install

Pick whichever fits your workflow. All four produce the same application.

### Pacman repository (no AUR account needed)

A self-hosted `pacman` repository is published to GitHub Pages by CI, so you
get automatic updates with plain `pacman`:

```bash
sudo tee /etc/pacman.d/stratoshark.conf >/dev/null <<'EOF'
[stratoshark]
SigLevel = Optional TrustAll
Server = https://clouxyyy.github.io/stratoshark-linux/$arch
EOF

sudo sed -i '/^\[stratoshark\]/d' /etc/pacman.conf
sudo sed -i '/stratoshark.conf/d' /etc/pacman.conf
echo 'Include = /etc/pacman.d/stratoshark.conf' | sudo tee -a /etc/pacman.conf >/dev/null

sudo pacman -Sy stratoshark      # install
sudo pacman -Syu                 # update later
```

> The repo is unsigned, hence `TrustAll`. If you prefer signatures, download
> the package and verify the checksum by hand.

Remove it again with:

```bash
sudo pacman -Rns stratoshark
sudo sed -i '/stratoshark.conf/d' /etc/pacman.conf
```

### AUR

Available once AUR registration reopens (it is currently paused upstream):

```bash
yay -S stratoshark      # or: paru -S stratoshark
```

### Prebuilt package (GitHub Releases)

Every tagged release ships an `x86_64` package built in CI:

```bash
# download stratoshark-<version>-x86_64.pkg.tar.zst from the Releases page
sudo pacman -U stratoshark-<version>-x86_64.pkg.tar.zst
```

### Build the package yourself

```bash
git clone https://github.com/Clouxyyy/stratoshark-linux
cd stratoshark-linux
makepkg -si
```

### Portable tarball (no install, no root)

```bash
git clone https://github.com/Clouxyyy/stratoshark-linux
cd stratoshark-linux
./build.sh                       # compiles and packages into dist/
tar -xzf dist/stratoshark-ssv*-linux-x86_64.tar.gz -C dist
./dist/stratoshark-ssv*-linux-x86_64/stratoshark
```

The package installs under `/opt/stratoshark` and exposes only
`/usr/bin/stratoshark`, so it does **not** conflict with the system `wireshark`
package (it bundles its own `libwireshark`/`libwiretap`/`libwsutil`).

## Requirements (Arch / EndeavourOS)

Runtime dependencies are declared in the `PKGBUILD`; `makepkg -si` and the AUR
package install them for you. For the portable build:

```bash
sudo pacman -S --needed base-devel cmake ninja git \
  qt6-base qt6-multimedia qt6-5compat qt6-tools qt6-svg \
  libpcap libnl libgcrypt gnutls zstd lz4 brotli c-ares speexdsp glib2 \
  libssh libmaxminddb minizip lua sbc libxml2 libnghttp2 libnghttp3 libxslt \
  falcosecurity-libs jsoncpp re2 onetbb pkgconf
```

`falcosecurity-libs` provides `libsinsp` + `libscap` (the syscall engine);
`onetbb` provides `intel-tbb`. `scap-dkms` is optional and only needed for
**live local capture** (eBPF also works without it on most kernels).

> Only Arch-based distributions are supported. The dependency names above are
> Arch package names; on other distros you would need the equivalent `-dev`
> packages plus `falcosecurity-libs` built from
> [falco libs](https://github.com/falcosecurity/libs).

## Capture system calls

The build ships capture helpers in `extcap/stratoshark/`:

| Tool        | Purpose                                             |
|-------------|-----------------------------------------------------|
| `dumpcalls` | Capture local system calls (Linux)                  |
| `sshdig`    | Capture from a remote host over SSH (via sysdig)    |
| `falcodump` | Capture logs via Falco plugins (e.g. CloudTrail)    |

Live capture of local syscalls uses the `scap` kernel module (`scap-dkms`).
To capture as a **normal user** (the GUI itself stays unprivileged), run the
setup helper once:

```bash
sudo pacman -S --needed libcap patchelf scap-dkms
./setup-capture.sh
```

It pins an absolute RUNPATH on `dumpcalls`, grants the required capabilities,
loads `scap` and persists it via `/etc/modules-load.d/scap.conf`. If you rebuild
or move `dist/`, re-run it. Afterwards pick an interface in Stratoshark.

> **Installed from the package?** `setup-capture.sh` targets the portable
> `dist/` tree. For a packaged install, point it at the system path:
> `./setup-capture.sh /opt/stratoshark`

You can also open existing captures produced by the
[`sysdig`](https://github.com/draios/sysdig) CLI or Falco (`.scap` files).

## Version

| Component   | Version                     |
|-------------|-----------------------------|
| Stratoshark | `1.0.0rc2` (tag `ssv1.0.0rc2`) |
| Arch        | `x86_64`                    |

To build another upstream tag:

```bash
./build.sh --tag ssv1.1.0rc0
# list tags:
git ls-remote --tags https://gitlab.com/wireshark/wireshark.git | grep ssv
```

For a release, bump `pkgver` in `PKGBUILD`, regenerate `.SRCINFO`
(`makepkg --printsrcinfo > .SRCINFO`), commit, then tag `v<version>` and push.
CI publishes the package and portable tarball to the GitHub release.

## build.sh options

```
./build.sh --help
  -t, --tag TAG     Upstream tag to build (default: ssv1.0.0rc2)
  -j, --jobs N      Parallel jobs (default: nproc)
  -c, --clean       Remove previous source/build trees first
  -d, --dist        Repackage the existing build into dist/ (no recompile)
```

## Troubleshooting

| Symptom | Fix |
|---|---|
| Qt platform plugin error on Wayland | `QT_QPA_PLATFORM=wayland ./stratoshark` (or `xcb`) |
| `dumpcalls` shows no interfaces | `sudo modprobe scap`; re-run `./setup-capture.sh` |
| Permission denied capturing | capabilities were lost after a rebuild: re-run `./setup-capture.sh` |
| Build fails on `libsinsp` | ensure `falcosecurity-libs` is installed (`pacman -S falcosecurity-libs`) |

## License

Stratoshark and Wireshark are licensed under the **GNU GPL v2 or later**.
This repository only contains build scripts; the compiled output is subject to
the same license. See [`LICENSE`](LICENSE). Source for the exact version built
here: <https://gitlab.com/wireshark/wireshark/-/tree/ssv1.0.0rc2>.

## Credits

- [Wireshark Foundation](https://www.wireshark.org/) — Stratoshark / Wireshark
- [Sysdig](https://sysdig.com/) and [Falco](https://falco.org/) — libsinsp / libscap
