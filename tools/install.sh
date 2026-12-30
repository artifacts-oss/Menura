#!/bin/sh
# Installs Menura. Build it first with `tools/blood.sh build -o bin/menura`.
#
#   sudo tools/install.sh                      # in /usr
#   sudo PREFIX=/usr/local tools/install.sh    # somewhere else
#   DESTDIR=.build/stage tools/install.sh       # in a staging tree, to make a package
#
# Needs patchelf and readelf (binutils).
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
PREFIX=${PREFIX:-/usr}
DESTDIR=${DESTDIR:-}
dest=$DESTDIR$PREFIX
id=mx.artifacts.Menura

fail() { echo "install.sh: $*" >&2; exit 1; }

for tool in patchelf readelf; do
    command -v "$tool" >/dev/null || fail "$tool is missing"
done
[ -x "$root/bin/menura" ] || fail "bin/menura is missing: run tools/blood.sh build -o bin/menura"
# Without its headers pkg/ui builds without wgpu and doesn't warn: the window wouldn't open.
readelf -d "$root/bin/menura" | grep -q 'NEEDED.*\[libwgpu_native\.so\]' ||
    fail "bin/menura is built without wgpu-native: is webgpu.h in /usr/local/include/webgpu?"
# The first one is what a build without Docker links; the second is the container's copy.
for wgpu in /usr/local/lib/libwgpu_native.so "$root/bin/libwgpu_native.so" ''; do
    [ ! -f "$wgpu" ] || break
done
[ -n "$wgpu" ] || fail "libwgpu_native.so is missing: run tools/blood.sh build -o bin/menura"

install -d "$dest/bin"
# pkg/ui leaves /usr/local/lib as the library path. The copy is patched before it is put in
# place, so that a running player isn't modified.
tmp=$(mktemp "$dest/bin/.menura.XXXXXX")
trap 'rm -f "$tmp"' EXIT
cp "$root/bin/menura" "$tmp"
patchelf --set-rpath '$ORIGIN/../lib/menura' "$tmp"
chmod 755 "$tmp"
mv -f "$tmp" "$dest/bin/menura"

install -Dm644 "$wgpu" "$dest/lib/menura/libwgpu_native.so"
install -Dm644 -t "$dest/share/applications" "$root/data/$id.desktop"
install -Dm644 -t "$dest/share/metainfo" "$root/data/$id.metainfo.xml"
for icon in "scalable/apps/$id.svg" "symbolic/apps/$id-symbolic.svg"; do
    install -Dm644 "$root/data/icons/hicolor/$icon" "$dest/share/icons/hicolor/$icon"
done
install -Dm644 -t "$dest/share/licenses/menura" "$root/COPYING" "$root/data/THIRD-PARTY-NOTICES"

# In a package, the distribution's own triggers update the caches.
if [ -z "$DESTDIR" ]; then
    if command -v gtk-update-icon-cache >/dev/null; then
        gtk-update-icon-cache -q -f -t "$dest/share/icons/hicolor" || true
    fi
    if command -v update-desktop-database >/dev/null; then
        update-desktop-database -q "$dest/share/applications" || true
    fi
fi
