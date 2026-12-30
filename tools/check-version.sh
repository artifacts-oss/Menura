#!/bin/sh
# Checks that package.blood, the newest <release> of the metainfo and the About dialog have the same
# version and, if a tag is given, that it is that version too. Prints the version.
#
#   tools/check-version.sh [v0.1.0]
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)

package=$(sed -n 's/^ *version: *"\([^"]*\)".*/\1/p' "$root/package.blood" | head -n 1)
metainfo=$(sed -n 's/.*<release [^>]*version="\([^"]*\)".*/\1/p' "$root/data/mx.artifacts.Menura.metainfo.xml" | head -n 1)
about=$(sed -n 's/^const VERSION: str = "\([^"]*\)".*/\1/p' "$root/src/view/window.blood" | head -n 1)

fail() { echo "check-version: $*" >&2; exit 1; }
[ -n "$package" ] || fail "package.blood has no version"
[ "$package" = "$metainfo" ] ||
    fail "package.blood is at $package but the first <release> of the metainfo is '$metainfo'"
[ "$package" = "$about" ] || fail "package.blood is at $package but VERSION in src/view/window.blood is '$about'"
[ -z "${1:-}" ] || [ "$1" = "v$package" ] || fail "the tag is $1 but the version is $package"
echo "$package"
