#!/bin/sh

set -eu
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

# https://ghostty.org/docs/install/build
VERSION_TYPE=${1:-release}
GHOSTTY_VERSION=${2:-1.4.0}
DISTRO=$(lsb_release -sc)

case "$VERSION_TYPE" in
tip)
  DEBIAN_SUFFIX="0~nightly"
  SOURCE_FILENAME="ghostty-source"
  SOURCE_URL="https://github.com/ghostty-org/ghostty/releases/download/tip/$SOURCE_FILENAME.tar.gz"
  MINISIG_URL="$SOURCE_URL.minisig"
    ;;
release)
  DEBIAN_SUFFIX="0~ppa2"
  if [ "$DISTRO" = kali-rolling ]; then
    DEBIAN_SUFFIX="1kali1"
  fi
  SOURCE_FILENAME="ghostty-$GHOSTTY_VERSION"
  SOURCE_URL="https://release.files.ghostty.org/$GHOSTTY_VERSION/$SOURCE_FILENAME.tar.gz"
  MINISIG_URL="$SOURCE_URL.minisig"
    ;;
*)
  echo "Usage: $0 [tip|release] [stable-version]" >&2
  exit 1
  ;;
esac

# Use codenames for Debian and Kali and the numeric release for Ubuntu.
case "$(lsb_release -si)" in
  Ubuntu) DISTRO_VERSION=$(lsb_release -sr) ;;
  *) DISTRO_VERSION=$DISTRO ;;
esac

BUILD_DIR=$(mktemp -d)
trap 'rm -rf "$BUILD_DIR"' EXIT
cd "$BUILD_DIR"

echo "Fetch Ghostty Source"
wget -nv --tries=3 "$SOURCE_URL"
wget -nv --tries=3 "$MINISIG_URL"

minisign -Vm "$SOURCE_FILENAME.tar.gz" -P RWQlAjJC23149WL2sEpT/l0QKy7hMIFhYdQOFy0Z7z7PbneUgvlsnYcV
rm "$SOURCE_FILENAME.tar.gz.minisig"

tar -xzmf "$SOURCE_FILENAME.tar.gz"

cd ghostty-*/

if [ "$VERSION_TYPE" = tip ]; then
  GHOSTTY_VERSION=$(cat VERSION)
elif [ "$(cat VERSION)" != "$GHOSTTY_VERSION" ]; then
  echo "Source archive version does not match $GHOSTTY_VERSION" >&2
  exit 1
fi

echo "Fetch Zig Cache"
ZIG_GLOBAL_CACHE_DIR=vendor-zig-cache ./nix/build-support/fetch-zig-cache.sh

echo "Materialize --system pkg dir for zig 0.17 (see fetch-ghostty-orig-source.sh)"
"$REPO_DIR/build-ppa/materialize-zig-pkgs.sh" "$PWD"

echo "Copy debian/ packaging"
cp -r "$REPO_DIR/build-ppa/ghostty/debian" ./debian

# Apply distro-specific patches to debian/ packaging
BUILD_DEP_CHECK=-d
case "$DISTRO_VERSION" in
  kali-rolling)
    test "$(dpkg --print-architecture)" = amd64
    # The build image provides the verified upstream compiler in /usr/local.
    # Resolve shared library dependencies from the resulting ELF files.
    sed -i -e 's/^[[:space:]]*zig0\.17$/               gettext/' \
      -e '/^Depends:/,/^Provides:/{ /^Depends:/c\Depends: ${shlibs:Depends}, ${misc:Depends}, default-dbus-session-bus | dbus-session-bus
        /^Provides:/!d
      }' debian/control
    # An absolute path also works for D-Bus activation on non-systemd sessions.
    export GHOSTTY_BUILD_FLAGS="-Dgtk-wayland=true -Dgtk-x11=true -Dinstalled-exe-path=/usr/bin/ghostty"
    # The Zig install step copies the compiled entry without tic's symlink.
    printf '%s\n' 'usr/share/terminfo/x/xterm-ghostty usr/share/terminfo/g/ghostty' \
      > debian/ghostty.links
    BUILD_DEP_CHECK=
    # Kali's HarfBuzz supports the upstream binding. Keep the bz2 workaround
    # only when the system has no bzip2 pkg-config module.
    sed -i '/^002-harfbuzz\.patch$/d' debian/patches/series
    if pkgconf --exists bzip2; then
      sed -i '/^001-bzip2-to-bz2\.patch$/d' debian/patches/series
    fi
    ;;
  "trixie" | "forky")
    # Noble/trixie/forky: no libgtk4-layer-shell
    sed -i 's/-Doptimize=ReleaseFast/-Doptimize=ReleaseFast -fno-sys=gtk4-layer-shell/' debian/rules
    sed -i -e '/libgtk4-layer-shell0/d' -e '/libgtk4-layer-shell-dev/d' debian/control
    ;;
esac

# Binary-only dpkg-buildpackage does not apply quilt patches automatically.
# Quilt returns 2 when there are no patches left to apply.
QUILT_PATCHES=debian/patches quilt push -a || [ $? -eq 2 ]

# Generate changelog entry with correct version and distro
CLEAN_GHOSTTY_VERSION=$(echo "$GHOSTTY_VERSION" | sed "s/-/+/g")
DEBIAN_VERSION="$CLEAN_GHOSTTY_VERSION-$DEBIAN_SUFFIX"

# Prepend a new changelog entry for this build
DEBEMAIL="kasberg.mike@gmail.com" DEBFULLNAME="Mike Kasberg" \
  dch --newversion "$DEBIAN_VERSION" --distribution "$DISTRO" "Build for $DISTRO."

echo "Build Debian Package"
ZIG=zig dpkg-buildpackage -b -us -uc ${BUILD_DEP_CHECK:+"$BUILD_DEP_CHECK"}

# Move the build artifacts back to the build-binary directory
mv ../ghostty_*.buildinfo ../ghostty_*.changes "$SCRIPT_DIR/"

# Append the distro version to the .deb filename to distinguish builds for
# different distros (e.g. 26.04, trixie, forky) that would otherwise share
# the same Debian filename and collide in the GitHub release.
for f in ../ghostty_*.deb; do
  package=$(basename "$f" .deb)
  mv "$f" "$SCRIPT_DIR/${package}_${DISTRO_VERSION}.deb"
done

echo "Build complete!"
ls -la "$SCRIPT_DIR"/ghostty_*.deb
