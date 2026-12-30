#!/bin/sh
# Installs in /opt/packaging the tools that tools/package.sh needs. Only for tools/Dockerfile.
set -eu

NFPM_VERSION=2.49.2
APPIMAGETOOL_VERSION=1.9.1
RUNTIME_VERSION=20251108
EXCLUDELIST_COMMIT=c6b215fdd8b3d4df8de5e78debbe34ebea454259
EXCLUDELIST_SHA256=50db0f894f34b169c47a5cbc0c17dbab61e9edebca5bc8269a1e6ac1bf4bdad9

arch=$(uname -m)
case "$arch" in
    x86_64)
        nfpm_arch=x86_64
        nfpm_sha256=494554fc9105c0bcea5c5e8e6cb9b4ac155ff5b22f27501c9e9e8d8803ca1c15
        appimagetool_sha256=ed4ce84f0d9caff66f50bcca6ff6f35aae54ce8135408b3fa33abfc3cb384eb0
        runtime_sha256=2fca8b443c92510f1483a883f60061ad09b46b978b2631c807cd873a47ec260d ;;
    aarch64)
        nfpm_arch=arm64
        nfpm_sha256=c8fbda66464c76d0dff238ac6edbca5d818c14b333a10611f7dd9a492b7cefde
        appimagetool_sha256=f0837e7448a0c1e4e650a93bb3e85802546e60654ef287576f46c71c126a9158
        runtime_sha256=00cbdfcf917cc6c0ff6d3347d59e0ca1f7f45a6df1a428a0d6d8a78664d87444 ;;
    *) echo "install-packaging: x86_64 or aarch64 only" >&2; exit 1 ;;
esac

apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends desktop-file-utils file

fetch() { # URL SHA256 FILE
    curl -fsSL -o "$3" "$1"
    echo "$2  $3" | sha256sum -c -
}
mkdir -p /opt/packaging
cd /opt/packaging
github=https://github.com
fetch "$github/goreleaser/nfpm/releases/download/v$NFPM_VERSION/nfpm_${NFPM_VERSION}_Linux_$nfpm_arch.tar.gz" \
    "$nfpm_sha256" nfpm.tar.gz
tar -xzf nfpm.tar.gz nfpm
fetch "$github/AppImage/appimagetool/releases/download/$APPIMAGETOOL_VERSION/appimagetool-$arch.AppImage" \
    "$appimagetool_sha256" appimagetool.AppImage
# There is no FUSE in a container.
chmod +x appimagetool.AppImage
./appimagetool.AppImage --appimage-extract >/dev/null
mv squashfs-root appimagetool
chmod -R a+rX appimagetool
fetch "$github/AppImage/type2-runtime/releases/download/$RUNTIME_VERSION/runtime-$arch" \
    "$runtime_sha256" runtime
fetch "https://raw.githubusercontent.com/AppImage/pkg2appimage/$EXCLUDELIST_COMMIT/excludelist" \
    "$EXCLUDELIST_SHA256" excludelist
rm nfpm.tar.gz appimagetool.AppImage
