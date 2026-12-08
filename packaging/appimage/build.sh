#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "$0")/../.." && pwd)
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
appdir="$stage/vTablet.AppDir"
mkdir -p "$appdir/usr/share/licenses/vtablet-au" "$root/dist"

cd "$root/server"
# Link statically to avoid requiring the build host's glibc on older systems.
CGO_ENABLED=1 GOAMD64=v1 go build -mod=readonly -tags netgo,osusergo -trimpath -buildvcs=false \
  -ldflags='-linkmode external -extldflags "-static"' -o "$appdir/AppRun" .
cp "$root/LICENSE" "$appdir/usr/share/licenses/vtablet-au/"
cp "$root/client/web/icons/Icon-512.png" "$appdir/vtablet.png"
cat > "$appdir/vtablet.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=vTablet-AU Receiver
Exec=AppRun
Icon=vtablet
Terminal=true
Categories=Utility;
DESKTOP
ARCH=x86_64 appimagetool "$appdir" "$root/dist/vTablet-AU-x86_64.AppImage"
