#!/bin/sh
# Runs a command in the build container (tools/Dockerfile), at the root of the project.
#
#   tools/container.sh blood check
#
# The image is built the first time and whenever the files that define it change.
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
blood_home=${BLOOD_HOME:-$HOME/.blood}
# Docker would create the missing folder as root, and then the compiler couldn't be installed there.
[ -x "$blood_home/bin/blood" ] || {
    echo "container.sh: can't find $blood_home/bin/blood: run tools/install-blood.sh" >&2
    exit 1
}

image=menura-build:$(cd "$root/tools" && cat Dockerfile install-deps.sh install-packaging.sh | sha256sum | cut -c1-12)
docker image inspect "$image" >/dev/null 2>&1 || {
    echo "container.sh: preparing the build image (first time only)" >&2
    docker build -q -t "$image" "$root/tools" >&2
}
mkdir -p "$HOME/.cache/blood"
# Same paths and user as outside, to share the Blood cache.
exec docker run --rm --init --user "$(id -u):$(id -g)" \
    -e HOME="$HOME" -e BLOOD_HOME="$blood_home" -e SOURCE_DATE_EPOCH \
    -e PATH="$blood_home/bin:/usr/local/bin:/usr/bin:/bin" \
    -v "$blood_home:$blood_home:ro" -v "$HOME/.cache/blood:$HOME/.cache/blood" \
    -v "$root:$root" -w "$root" "$image" "$@"
