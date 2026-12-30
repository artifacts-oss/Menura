#!/bin/sh
# Installs the version of the Blood compiler that builds Menura in ~/.blood.
#
#   tools/install-blood.sh
#
# Both the installer (by commit) and the compiler (by SHA-256) are pinned.
set -eu

BLOOD_VERSION=0.0.26
BLOOD_COMMIT=5e39bf1df33b6f948a10ad29dc8060682bf0233d

case "$(uname -sm)" in
    "Linux x86_64")
        host=linux-x86_64
        sha256=48d8559540831112ae35d5699db990eec5176566eee8e3ac29505fd34e62c1e6 ;;
    "Linux aarch64")
        host=linux-arm64
        sha256=5dfb7513c951b806aa32caf6c2bfedefd07e509571634624f5f27062ad219870 ;;
    *) echo "install-blood: Linux x86_64 or aarch64 only" >&2; exit 1 ;;
esac

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
archive=blood-$BLOOD_VERSION-$host.tar.gz
curl -fsSL -o "$tmp/install.sh" \
    "https://raw.githubusercontent.com/anomalyco/blood/$BLOOD_COMMIT/tools/install/install.sh"
curl -fsSL -o "$tmp/$archive" \
    "https://github.com/anomalyco/blood/releases/download/v$BLOOD_VERSION/$archive"
echo "$sha256  $archive" > "$tmp/SHA256SUMS.txt"
sh "$tmp/install.sh" --version "$BLOOD_VERSION" --archive "$tmp/$archive" --checksums "$tmp/SHA256SUMS.txt"
