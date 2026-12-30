#!/bin/sh
# Installs what is needed to build Menura on Debian 12 or newer and Ubuntu 22.04 or newer
# (x86_64 and aarch64).
#
#   sudo sh tools/install-deps.sh
#
# tools/Dockerfile uses it too. Blood only lets a downloaded package (pkg/ui)
# include headers from system paths, so they have to be in
# /usr/include and /usr/local/include, not in a project folder.
set -eu

LLVM_VERSION=19
WGPU_VERSION=v29.0.1.1

[ "$(id -u)" = 0 ] || { echo "install-deps: run it as root" >&2; exit 1; }
case "$(uname -sm)" in
    "Linux x86_64")
        wgpu_arch=x86_64
        wgpu_sha256=95a4d90c071005a98d03eab348beaa6b07e16eb00d1dcdb9f8348f75eb97ec5a ;;
    "Linux aarch64")
        wgpu_arch=aarch64
        wgpu_sha256=015fcdf1dbae82e614a783cc38017e5399ae0927a889fe9b69c9b664bc61b47a ;;
    *) echo "install-deps: Linux x86_64 or aarch64 only" >&2; exit 1 ;;
esac

export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y --no-install-recommends ca-certificates curl

# Debian 12 and Ubuntu 22.04 don't package this LLVM version: take it from apt.llvm.org.
if ! apt-cache show "clang-$LLVM_VERSION" >/dev/null 2>&1; then
    codename=$(. /etc/os-release && echo "$VERSION_CODENAME")
    curl -fsSL -o /dev/null "https://apt.llvm.org/$codename/dists/llvm-toolchain-$codename-$LLVM_VERSION/Release" || {
        echo "install-deps: neither this system nor apt.llvm.org has clang-$LLVM_VERSION for '$codename'" >&2; exit 1
    }
    mkdir -p /etc/apt/keyrings
    curl -fsSL -o /etc/apt/keyrings/apt.llvm.org.asc https://apt.llvm.org/llvm-snapshot.gpg.key
    echo "deb [signed-by=/etc/apt/keyrings/apt.llvm.org.asc] https://apt.llvm.org/$codename/ llvm-toolchain-$codename-$LLVM_VERSION main" \
        > /etc/apt/sources.list.d/llvm.list
    # A source that fails would break every later apt-get update.
    apt-get update || { rm -f /etc/apt/sources.list.d/llvm.list; exit 1; }
fi

apt-get install -y --no-install-recommends \
    unzip git binutils patchelf "clang-$LLVM_VERSION" "lld-$LLVM_VERSION" libc6-dev \
    libasound2-dev libvorbis-dev \
    libwayland-dev libxcb1-dev libxcb-randr0-dev libxkbcommon-dev \
    libharfbuzz-dev libfontconfig-dev libfreetype-dev libdbus-1-dev

if [ ! -f /usr/local/lib/libwgpu_native.so ]; then
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    curl -fsSL -o "$tmp/wgpu.zip" \
        "https://github.com/gfx-rs/wgpu-native/releases/download/$WGPU_VERSION/wgpu-linux-$wgpu_arch-release.zip"
    echo "$wgpu_sha256  $tmp/wgpu.zip" | sha256sum -c -
    unzip -q "$tmp/wgpu.zip" -d "$tmp/wgpu"
    mkdir -p /usr/local/include /usr/local/lib
    cp -r "$tmp/wgpu/include/webgpu" /usr/local/include/
    install -m 0755 "$tmp/wgpu/lib/libwgpu_native.so" /usr/local/lib/
    ldconfig
fi
