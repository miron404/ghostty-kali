#!/bin/bash

set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

if [ "$#" -ne 3 ]; then
  echo "Usage: $0 <ghostty-version> <zig-version> <package.deb>" >&2
  exit 1
fi
version=$1
zig_version=$2
package=$(realpath "$3")

test "$(dpkg-deb -f "$package" Architecture)" = amd64
test "$(dpkg-deb -f "$package" Package)" = ghostty
apt-get -o Acquire::Retries=3 --error-on=any update
apt-get -o Acquire::Retries=3 install -y --no-install-recommends "$package"

# Check the installed ELF files before installing any graphical test tools.
dpkg -L ghostty | while IFS= read -r path; do
  case "$path" in
    /usr/bin/ghostty | *.so | *.so.*)
      libraries=$(ldd "$path")
      printf '%s\n' "$libraries"
      if grep -Fq 'not found' <<< "$libraries"; then
        echo "Missing library for $path" >&2
        exit 1
      fi
      ;;
  esac
done

version_output=$(ghostty --version)
printf '%s\n' "$version_output"
grep -Fx "Ghostty $version" <<< "$version_output"
grep -Fx "  - Zig version   : $zig_version" <<< "$version_output"
grep -Fx '  - libadwaita    : enabled' <<< "$version_output"
grep -Fx '  - libX11        : enabled' <<< "$version_output"
grep -Fx '  - libwayland    : enabled' <<< "$version_output"

app_id=com.mitchellh.ghostty
desktop_file=/usr/share/applications/$app_id.desktop
dbus_service=/usr/share/dbus-1/services/$app_id.service
test -f "/usr/share/metainfo/$app_id.metainfo.xml"
infocmp -x xterm-ghostty >/dev/null
infocmp -x ghostty >/dev/null
grep -Fx 'DBusActivatable=true' "$desktop_file"
grep -Fx "Name=$app_id" "$dbus_service"
grep -q '^Exec=/usr/bin/ghostty ' "$dbus_service"

apt-get -o Acquire::Retries=3 install -y --no-install-recommends \
  dbus-daemon desktop-file-utils fonts-dejavu-core libgl1-mesa-dri \
  libglib2.0-bin x11-utils xauth xvfb
desktop-file-validate "$desktop_file"

smoke_home=$(mktemp -d)
trap 'rm -rf "$smoke_home"' EXIT
mkdir -m 0700 "$smoke_home/runtime"
# Desktop activation otherwise uses nobody's login shell (nologin).
mkdir -p "$smoke_home/.config/ghostty"
printf '%s\n' 'command = /bin/bash' > "$smoke_home/.config/ghostty/config.ghostty"
chown -R nobody:nogroup "$smoke_home"
cd "$smoke_home"
runuser -u nobody -- env HOME="$smoke_home" XDG_RUNTIME_DIR="$smoke_home/runtime" \
  GDK_BACKEND=x11 LIBGL_ALWAYS_SOFTWARE=1 GSK_RENDERER=cairo \
  xvfb-run -a dbus-run-session -- bash -seuo pipefail -- "$app_id" <<'SMOKE'
app_id=$1
gdbus call --session --timeout 30 --dest "$app_id" \
  --object-path /com/mitchellh/ghostty --method org.freedesktop.Application.Activate '{}'
for ((attempt = 0; attempt < 20; attempt++)); do
  windows=$(xwininfo -root -tree)
  ids=$(awk -v class="\"$app_id\"" 'index($0, class) {print $1}' <<< "$windows")
  if [ -n "$ids" ]; then
    while IFS= read -r id; do
      window=$(xwininfo -id "$id") || continue
      if [[ "$window" == *"Map State: IsViewable"* ]]; then
        printf '%s\n' "$window"
        exit 0
      fi
    done <<< "$ids"
  fi
  sleep 1
done
printf '%s\n' "$windows" >&2
echo "Ghostty did not map an X11 window" >&2
exit 1
SMOKE
