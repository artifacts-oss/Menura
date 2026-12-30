#!/bin/sh
# Runs `blood` with the native dependencies available.
#
#   tools/blood.sh check | test | build --dev -o bin/menura | ...
#
# Uses the system if it already has the headers (tools/install-deps.sh); otherwise, a
# container with them. MENURA_NATIVE=1 / MENURA_NATIVE=0 forces the choice.
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
blood_home=${BLOOD_HOME:-$HOME/.blood}
[ -x "$blood_home/bin/blood" ] || { echo "blood.sh: can't find $blood_home/bin/blood" >&2; exit 1; }

native=${MENURA_NATIVE:-}
if [ -z "$native" ]; then
    if [ -f /usr/local/include/webgpu/webgpu.h ] && [ -f /usr/include/alsa/asoundlib.h ]; then
        native=1
    else
        native=0
    fi
fi
if [ "$native" = 1 ]; then
    cd "$root"
    BLOOD_CC=${BLOOD_CC:-clang-19} exec "$blood_home/bin/blood" "$@"
fi

# The program needs wgpu-native at run time, and it isn't installed outside the container.
if [ "${1:-}" = build ] && [ ! -e "$root/bin/libwgpu_native.so" ]; then
    mkdir -p "$root/bin"
    "$root/tools/container.sh" cat /usr/local/lib/libwgpu_native.so > "$root/bin/libwgpu_native.so.tmp"
    mv "$root/bin/libwgpu_native.so.tmp" "$root/bin/libwgpu_native.so"
fi
exec "$root/tools/container.sh" blood "$@"
