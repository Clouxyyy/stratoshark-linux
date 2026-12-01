# Stratoshark for Linux

> Unofficial community build of [Stratoshark](https://stratoshark.org/) for Linux.

Stratoshark is a sibling application of [Wireshark](https://www.wireshark.org/)
for analyzing **system calls and log messages** (instead of network packets).
Upstream ships installers for Windows and macOS only; on Linux you have to build
it yourself. This repository automates that build and packages a portable tree.

> **Not affiliated with the Wireshark Foundation.** This is an unofficial,
> community-maintained build script. All credit for Stratoshark goes to the
> Wireshark Foundation and the Sysdig / Falco project. See [License](#license).

## Pinned version

| Component   | Version                     |
|-------------|-----------------------------|
| Stratoshark | `1.0.0rc2` (tag `ssv1.0.0rc2`) |
| Arch        | `x86_64`                    |

Bump the tag with `./build.sh --tag <tag>` (list tags with
`git ls-remote --tags https://gitlab.com/wireshark/wireshark.git | grep ssv`).

## Requirements (Arch Linux / EndeavourOS)

```bash
sudo pacman -S --needed base-devel cmake ninja git \
  qt6-base qt6-multimedia qt6-5compat qt6-tools qt6-svg \
  libpcap libnl libgcrypt gnutls zstd lz4 brotli c-ares speexdsp glib2 \
  libssh libmaxminddb minizip lua sbc libxml2 libnghttp2 libnghttp3 libxslt \
  falcosecurity-libs uthash jsoncpp re2 intel-tbb scap-dkms pkgconf flex bison
```

`falcosecurity-libs` provides `libsinsp` + `libscap` (the syscall engine).
`scap-dkms` is optional and only needed for **live local capture** (it builds a
kernel module; eBPF also works without it on most kernels).

On other distributions, install the equivalent `-dev`/`-devel` packages for the
list above, plus `falcosecurity-libs` built from
[falco libs](https://github.com/falcosecurity/libs).

## Build

```bash
git clone git@github.com:Clouxyyy/stratoshark-linux.git
cd stratoshark-linux
./build.sh            # clone upstream tag + configure + compile + package
./setup-capture.sh    # one-time: enable live capture as a normal user
```

The first build takes roughly 10–15 minutes. When it finishes you get:

```
dist/stratoshark-ssv1.0.0rc2-linux-x86_64/        # portable run tree
dist/stratoshark-ssv1.0.0rc2-linux-x86_64.tar.gz  # shareable archive
```

### Run

```bash
tar -xzf dist/stratoshark-ssv1.0.0rc2-linux-x86_64.tar.gz -C dist
./dist/stratoshark-ssv1.0.0rc2-linux-x86_64/stratoshark
```

### Capture system calls

The build also produces capture helpers in `extcap/stratoshark/`:

| Tool        | Purpose                                             |
|-------------|-----------------------------------------------------|
| `dumpcalls` | Capture local system calls (Linux)                  |
| `sshdig`    | Capture from a remote host over SSH (via sysdig)    |
| `falcodump` | Capture logs via Falco plugins (e.g. CloudTrail)    |

Live capture of local syscalls uses the `scap` kernel module (`scap-dkms`).
To capture as a **normal user** (recommended — the GUI itself stays unprivileged),
run the setup helper once after building:

```bash
./setup-capture.sh
```

It loads the `scap` module (and persists it via `/etc/modules-load.d/scap.conf`)
and grants the required capabilities to `dumpcalls`. If you rebuild or move the
`dist/` directory, re-run it. Afterwards pick an interface in Stratoshark and
start capturing.

You can also open existing captures produced by the
[`sysdig`](https://github.com/draios/sysdig) CLI or Falco (`.scap` files).

## Options

```
./build.sh --help
  -t, --tag TAG     Upstream tag to build (default: ssv1.0.0rc2)
  -j, --jobs N      Parallel jobs (default: nproc)
  -c, --clean       Remove previous source/build trees first
  -d, --dist        Repackage the existing build into dist/ (no recompile)
```

## Arch package

A `PKGBUILD` is provided for building an installable package:

```bash
makepkg -si
```

## License

Stratoshark and Wireshark are licensed under the **GNU GPL v2 or later**.
This repository only contains build scripts; the compiled output is subject to
the same license. See [`LICENSE`](LICENSE). Source code for the exact version
built here: <https://gitlab.com/wireshark/wireshark/-/tree/ssv1.0.0rc2>.

## Credits

- [Wireshark Foundation](https://www.wireshark.org/) — Stratoshark / Wireshark
- [Sysdig](https://sysdig.com/) and [Falco](https://falco.org/) — libsinsp / libscap
