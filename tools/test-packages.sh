#!/bin/sh
# Checks the packages in dist/ from inside a clean container of a supported distribution:
#
#   docker run --rm -v "$PWD:/menura:ro" debian:12 sh /menura/tools/test-packages.sh
#
# The AppImage goes first, with only the libraries that it expects from the system, so that one
# that should be bundled and isn't can't come from the dependencies of the package.
set -eu
dist=$(cd "$(dirname "$0")/.." && pwd)/dist
arch=$(uname -m)

fail() { echo "test-packages: $*" >&2; exit 1; }

# Every library and symbol is found.
linked() {
    out=$(ldd -r "$1" 2>&1) || fail "ldd $1: $out"
    if echo "$out" | grep -E 'not found|undefined symbol'; then fail "$1 has unresolved libraries"; fi
}

# There is no display: the program has to get as far as saying so.
starts() {
    out=$("$@" 2>&1) && fail "$* should fail without a display"
    echo "$out" | grep -q 'no Wayland (WAYLAND_DISPLAY) or X11 (DISPLAY) display' ||
        fail "$* doesn't start: $out"
}

unset DISPLAY WAYLAND_DISPLAY
if command -v apt-get >/dev/null; then
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -qq
    asound=libasound2
    [ -z "$(apt-cache policy libasound2t64)" ] || asound=libasound2t64
    install() { apt-get install -y -qq --no-install-recommends "$@" >/dev/null; }
    install libgcc-s1 "$asound" libwayland-client0 libxcb1 libharfbuzz0b libfontconfig1 libfreetype6 libvulkan1
    package=$(ls "$dist"/menura_*_"$(dpkg --print-architecture)".deb)
else
    install() { dnf install -y -q --setopt=install_weak_deps=False "$@" >/dev/null; }
    install libgcc alsa-lib libwayland-client libxcb harfbuzz fontconfig freetype vulkan-loader
    package=$(ls "$dist"/menura-*."$arch".rpm)
fi

appimage=$(ls "$dist"/Menura-*"$arch".AppImage)
cd "$(mktemp -d)"
"$appimage" --appimage-extract >/dev/null
for file in squashfs-root/usr/bin/menura squashfs-root/usr/lib/menura/*; do linked "$file"; done
starts "$appimage" --appimage-extract-and-run
echo "ok: $(basename "$appimage")"

install "$package"
for file in /usr/bin/menura /usr/lib/menura/*; do linked "$file"; done
for file in applications/mx.artifacts.Menura.desktop metainfo/mx.artifacts.Menura.metainfo.xml \
    icons/hicolor/scalable/apps/mx.artifacts.Menura.svg; do
    [ -f "/usr/share/$file" ] || fail "/usr/share/$file is missing"
done
starts menura
echo "ok: $(basename "$package")"
