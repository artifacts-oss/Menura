#!/bin/sh
# Builds the program and leaves the .deb, the .rpm and the AppImage (with its .zsync) in dist/.
#
#   tools/package.sh
#
# Always in the build container, even if this system can build: its glibc would become the minimum.
set -eu
cd "$(dirname "$0")/.."

# Outside the container, which doesn't see the repository of a git worktree. Without git, as in the
# source code of a release, it is the date of the newest <release> of the metainfo.
release_date() {
    date -u +%s -d "$(sed -n 's/.*<release [^>]*date="\([^"]*\)".*/\1/p' data/mx.artifacts.Menura.metainfo.xml | head -n 1)"
}
SOURCE_DATE_EPOCH=${SOURCE_DATE_EPOCH:-$(git log -1 --format=%ct 2>/dev/null || release_date)}
export SOURCE_DATE_EPOCH
[ "${MENURA_BUILD_CONTAINER:-}" = 1 ] || exec tools/container.sh tools/package.sh

# The oldest glibc among the supported distributions: Ubuntu 22.04's.
MAX_GLIBC=2.35

VERSION=$(tools/check-version.sh)
case "$(uname -m)" in
    x86_64) NFPM_ARCH=amd64 ;;
    aarch64) NFPM_ARCH=arm64 ;;
    *) echo "package: x86_64 or aarch64 only" >&2; exit 1 ;;
esac

# Prints the glibc version that a tree of files needs, and fails if it is too new.
glibc() {
    # Relative relocations aren't a numbered version, but they need glibc 2.36.
    if find "$1" -type f -exec readelf -V {} + 2>/dev/null | grep -q GLIBC_ABI_DT_RELR; then
        echo "package: $1 has relative relocations (DT_RELR), which need glibc 2.36" >&2; exit 1
    fi
    version=$(find "$1" -type f -exec readelf -V {} + 2>/dev/null |
        grep -o 'GLIBC_[0-9.]*[0-9]' | sed 's/GLIBC_//' | sort -Vu | tail -n 1)
    [ -n "$version" ] || { echo "package: no program in $1" >&2; exit 1; }
    [ "$(printf '%s\n' "$version" "$MAX_GLIBC" | sort -V | tail -n 1)" = "$MAX_GLIBC" ] ||
        { echo "package: $1 needs glibc $version, newer than $MAX_GLIBC" >&2; exit 1; }
    echo "$version"
}

# The dot keeps Blood from loading what is inside as part of the project.
rm -rf .build dist
mkdir -p dist
# By default Blood builds for processors with AVX2 (x86-64-v3), which not all of them have.
BLOOD_CPU=generic tools/blood.sh build -o bin/menura
# For run.sh and install.sh, which use bin/ outside the container.
cp /usr/local/lib/libwgpu_native.so bin/

DESTDIR=.build/stage PREFIX=/usr tools/install.sh
GLIBC=$(glibc .build/stage)
export VERSION NFPM_ARCH GLIBC
for packager in deb rpm; do
    /opt/packaging/nfpm package --packager "$packager" --target dist/
done

tools/appimage.sh "$VERSION"
glibc .build/AppDir >/dev/null
ls -l dist
