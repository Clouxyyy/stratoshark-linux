# Maintainer: Clouxyyy <888ixy888@gmail.com>
#
# Unofficial Linux build of Stratoshark, installed self-contained under
# /opt/stratoshark so it does NOT conflict with the system `wireshark` package
# (this build bundles its own libwireshark/libwiretap/libwsutil).
#
pkgname=stratoshark
pkgver=1.0.0rc2
pkgrel=1
pkgdesc="Open-source system-call and log analyzer (unofficial Linux build of Stratoshark)"
arch=('x86_64')
url="https://github.com/Clouxyyy/stratoshark-linux"
license=('GPL-2.0-or-later')
depends=(
  glibc gcc-libs
  qt6-base qt6-multimedia qt6-5compat qt6-svg
  libpcap libnl libgcrypt gnutls zstd lz4 brotli c-ares speexdsp glib2
  libssh libmaxminddb minizip lua sbc libxml2 libnghttp2 libnghttp3 libxslt
  falcosecurity-libs jsoncpp re2 onetbb
)
makedepends=(cmake ninja qt6-tools pkgconf)
optdepends=(
  'scap-dkms: kernel module for live local system-call capture'
  'sysdig: command-line syscall capture and .scap files'
)
source=("wireshark-ssv${pkgver}.tar.gz::https://gitlab.com/wireshark/wireshark/-/archive/ssv${pkgver}/wireshark-ssv${pkgver}.tar.gz")
sha256sums=('f1de6f0ed326ca1de1a636bd8a86439e5028f71cd9a9990baa23975aed478f9f')

build() {
  cd "wireshark-ssv${pkgver}"
  cmake -S . -B build -GNinja \
    -DCMAKE_BUILD_TYPE=Release \
    -DBUILD_stratoshark=ON \
    -DBUILD_falcodump=ON \
    -DBUILD_dumpcalls=ON
  ninja -C build
}

check() {
  cd "wireshark-ssv${pkgver}"
  # The GUI binary must at least report its version from the run tree.
  QT_QPA_PLATFORM=offscreen ./build/run/stratoshark --version
}

package() {
  cd "wireshark-ssv${pkgver}"

  # Self-contained tree (binary uses RUNPATH $ORIGIN, libs sit alongside).
  install -d "$pkgdir/opt/stratoshark"
  cp -a build/run/. "$pkgdir/opt/stratoshark/"

  # Drop static libraries and build-only helpers that leak into the run tree.
  find "$pkgdir/opt/stratoshark" -maxdepth 1 -name '*.a' -delete
  rm -f "$pkgdir/opt/stratoshark"/{lemon,idl2wrs,radiotap-gen,dftest}

  # Expose the GUI binary on PATH.
  install -d "$pkgdir/usr/bin"
  ln -s /opt/stratoshark/stratoshark "$pkgdir/usr/bin/stratoshark"

  # Desktop entry.
  install -d "$pkgdir/usr/share/applications"
  cat > "$pkgdir/usr/share/applications/stratoshark.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Stratoshark
GenericName=System Call & Log Analyzer
Comment=Analyze system calls and logs (unofficial Linux build)
Exec=/opt/stratoshark/stratoshark %f
Terminal=false
Categories=Development;System;Network;
StartupWMClass=stratoshark
EOF
}
