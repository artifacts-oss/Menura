#!/bin/sh
# Builds the AppImage, with its .zsync, in dist/. tools/package.sh runs it in the build container.
#
#   tools/appimage.sh VERSION
set -eu
cd "$(dirname "$0")/.."
version=$1
arch=$(uname -m)
id=mx.artifacts.Menura
tools=/opt/packaging
appdir=.build/AppDir
lib=$appdir/usr/lib/menura

rm -rf "$appdir"
DESTDIR=$appdir PREFIX=/usr tools/install.sh

needed() { readelf -d "$1" | sed -n 's/.*(NEEDED).*\[\(.*\)\]/\1/p'; }
# The excludelist only has the x86 names of the dynamic loader.
excluded() {
    case "$1" in ld-linux*) return 0 ;; esac
    grep -q "^$1\( \|$\)" "$tools/excludelist"
}

# Bundles what isn't in the official excludelist, which are the libraries every desktop has and
# that must be the system's own. What those need in turn comes from the system as well.
bundle() {
    for name in $(needed "$1"); do
        if excluded "$name" || [ -e "$lib/$name" ]; then continue; fi
        path=$(ldd "$1" | awk -v name="$name" '$1 == name { print $3 }')
        [ -f "$path" ] || { echo "appimage: can't find $name" >&2; exit 1; }
        install -m 644 "$path" "$lib/$name"
        # The library path isn't inherited: each library has to find the others by itself.
        patchelf --set-rpath '$ORIGIN' "$lib/$name"
        package=$(dpkg -S "$(readlink -f "$path")" | sed 's/:.*//')
        install -Dm644 "/usr/share/doc/$package/copyright" "$appdir/usr/share/doc/$package/copyright"
        echo "appimage: bundled $name ($package)"
        bundle "$path"
    done
}
bundle "$appdir/usr/bin/menura"

# Not a symlink: the X11 window class is the name of the executable, which has to be "menura".
cat > "$appdir/AppRun" <<'APPRUN'
#!/bin/sh
exec "${APPDIR:-$(dirname "$(readlink -f "$0")")}/usr/bin/menura" "$@"
APPRUN
chmod 755 "$appdir/AppRun"
ln -s "usr/share/applications/$id.desktop" "$appdir/$id.desktop"
ln -s "usr/share/icons/hicolor/scalable/apps/$id.svg" "$appdir/$id.svg"
ln -s "$id.svg" "$appdir/.DirIcon"

# appimagetool leaves the .zsync in the current folder.
name=Menura-$version-$arch.AppImage
appdir=$(realpath "$appdir")
cd dist
ARCH=$arch VERSION=$version "$tools/appimagetool/AppRun" --no-appstream --runtime-file "$tools/runtime" \
    -u "gh-releases-zsync|artifacts-oss|Menura|latest|Menura-*$arch.AppImage.zsync" \
    "$appdir" "$name"
[ -f "$name.zsync" ] || { echo "appimage: $name.zsync wasn't created" >&2; exit 1; }
