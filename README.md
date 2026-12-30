# Menura

Hi-fi music player for Linux, written in [Blood](https://github.com/anomalyco/blood). It reads WAV, FLAC and Ogg Vorbis,
hands the samples to ALSA untouched, and shows what happens to the signal all the way to the card.

## Installation

The [releases](https://github.com/artifacts-oss/Menura/releases) have packages for x86-64:

| Package | For | Install or run |
|---|---|---|
| `.deb` | Debian 12, Ubuntu 22.04 and newer | `sudo apt install ./menura_*_amd64.deb` |
| `.rpm` | Fedora 40 and newer | `sudo dnf install ./menura-*.x86_64.rpm` |
| `.AppImage` | Other distributions with glibc 2.35 or newer | `chmod +x Menura-*.AppImage && ./Menura-*.AppImage` |

Drawing the window needs a Vulkan driver: the graphics card's or, more slowly, Mesa's software one. `SHA256SUMS` has the
checksums of the packages.

## Usage

From the source code:

```sh
./run.sh            # builds if needed and opens the player
./run.sh --build    # rebuilds first
```

The first time, the window invites you to add a folder ("Add Folder…" needs `zenity`). Folders,
language and style are in the main menu (☰) → Preferences. With the "Automatic" language, the system one
is used (`LC_ALL`, `LC_MESSAGES` or `LANG`) and, if it isn't available, English. With the "System" style,
the desktop's light or dark mode and accent color are followed; they are read from the freedesktop
portal (`org.freedesktop.appearance`) with `gdbus`.

The interface mimics a GNOME application built with libadwaita: header bar with a centered title,
a magnifying glass that opens the search bar, main menu, sidebar, dialogs, toasts that go away on their
own, and the Adwaita palette in light and dark. It doesn't use GTK, so the resemblance is visual only.

| Key | Action |
|---|---|
| Space | Play or pause |
| ← → | Skip 5 seconds |
| ↑ ↓, Page Up, Page Down | Move the selection |
| Enter or double click | Play the selection |
| Esc | Close the toast, the menu or the dialog; in the search box, clear and close it |
| F10 | Main menu |
| Ctrl+, | Preferences |
| Ctrl+? | Keyboard shortcuts |
| Ctrl+Q | Quit |

On GNOME on Wayland the window opens through XWayland, because GNOME doesn't draw a title bar for
windows that don't draw their own, and the graphics library doesn't do so yet. `MENURA_WAYLAND=1` forces
Wayland.

### Outputs

- **System**: goes through PipeWire or PulseAudio. It plays alongside other programs, but may resample.
- **Direct**: opens the card exclusively at the file's sample rate. If another program is using it, you are told.

The badge next to the output selector says whether playback is *bit-perfect*; clicking it explains why. The volume is
digital: only at 100 % are the samples left intact.

### If you hear clicks

In the panel, "Audio thread" should say "Real time". If it says "Normal priority", `rtkit` or
`busctl` is missing, and any program that uses the CPU can cause dropouts. A direct output doesn't depend
on this. If the window also uses a lot of CPU, it is being drawn without the graphics card: check
its driver (after updating the NVIDIA one you have to reboot).

### Saved data

- `~/.config/menura/settings.json`: folders, output, volume, shuffle, repeat, language and style.
- `~/.local/share/menura/library.json`: songs and metadata. It can be deleted: it is rebuilt on the next scan.

`XDG_CONFIG_HOME` and `XDG_DATA_HOME` are honored. It never writes to the music files.

## Development

```sh
tools/blood.sh test     # tests
tools/blood.sh check    # types
tools/blood.sh build --dev -o bin/menura
```

`tools/install-blood.sh` installs the compiler version the project uses in `~/.blood`. `tools/blood.sh` builds
in a Docker container (Debian 12) with the required headers. To build without Docker, install them on the system
(Debian 12, Ubuntu 22.04 or newer) with `sudo sh tools/install-deps.sh`.

### Desktop integration

The application ID is `mx.artifacts.Menura`. The icon follows the
[GNOME app icon guidelines](https://developer.gnome.org/hig/guidelines/app-icons.html): 128 px canvas,
standard palette and a 16 px symbolic version.

| File | Installed to |
|---|---|
| `data/mx.artifacts.Menura.desktop` | `$PREFIX/share/applications/` |
| `data/mx.artifacts.Menura.metainfo.xml` | `$PREFIX/share/metainfo/` |
| `data/icons/hicolor/scalable/apps/mx.artifacts.Menura.svg` | `$PREFIX/share/icons/hicolor/scalable/apps/` |
| `data/icons/hicolor/symbolic/apps/mx.artifacts.Menura-symbolic.svg` | `$PREFIX/share/icons/hicolor/symbolic/apps/` |
| `bin/menura` | `$PREFIX/bin/` |
| `libwgpu_native.so` | `$PREFIX/lib/menura/` |
| `COPYING`, `data/THIRD-PARTY-NOTICES` | `$PREFIX/share/licenses/menura/` |

After building, `tools/install.sh` installs everything (it needs `patchelf`):

```sh
tools/blood.sh build -o bin/menura
sudo tools/install.sh                     # in /usr
sudo PREFIX=/usr/local tools/install.sh   # somewhere else
```

With `DESTDIR` it installs into a staging tree, which is how the packages are made.

To check the desktop entry and the metainfo: `desktop-file-validate data/mx.artifacts.Menura.desktop` and
`appstreamcli validate --no-net data/mx.artifacts.Menura.metainfo.xml`.

The window identifies itself as `menura` (on Wayland by its title and on X11 by the executable), and the
`.desktop` file declares it with `StartupWMClass` so GNOME associates it with its icon. The executable must
be named `menura`.

### Packages

```sh
tools/package.sh    # leaves the .deb, the .rpm and the AppImage in dist/
docker run --rm -v "$PWD:/menura:ro" debian:12 sh /menura/tools/test-packages.sh
```

`tools/package.sh` always builds in the container, for any x86-64 processor and for glibc 2.35 (Ubuntu 22.04), and fails
if something needs a newer one. The dependencies of the `.deb` and the `.rpm` are in `nfpm.yaml`: when the program
links a new library, add it there. The AppImage bundles by itself what isn't in the
[official excludelist](https://github.com/AppImage/pkg2appimage/blob/master/excludelist).

To publish a version:

1. Set it in `package.blood` and add its `<release>`, with the notes, at the top of `<releases>` in the metainfo.
   `tools/check-version.sh` checks that they match.
2. Push the `v` tag, such as `v0.1.0`. GitHub Actions builds and tests the packages, and publishes them in a release
   with those notes.

### Layout

| Folder | Contents |
|---|---|
| `src/audio` | Format readers (`codec`), output (`alsa`, `kernel`, `realtime`), engine (`engine`), spectrum and signal verdict (`chain`) |
| `src/library` | Songs, tags, covers, scanning and data files |
| `src/app` | Application state and the messages that change it |
| `src/view` | Drawing; it changes nothing, it only sends messages |
| `src/i18n` | Interface texts: one file per language |
| `data` | Icon, desktop entry and metainfo |
| `src/queue.blood` | Playback order |
| `src/jobs.blood` | Background work |
| `src/desktop.blood` | Desktop appearance (portal) and choosing X11 on GNOME |
| `src/main.blood` | Startup: threads, channels and window |

### Adding a format

1. Write a reader in `src/audio/` with `open`, `read` and `seek`, like `wav.blood`. It delivers interleaved,
   left-aligned `i32` samples.
2. Add it to `Codec` and `Decoder` in `codec.blood`. The compiler points out every missing `match`.
3. Add tag reading in `src/library/tags.blood`.

### Adding a language

1. Copy `src/i18n/en.blood` to `src/i18n/xx.blood` (with the ISO 639-1 code), rename `en` and `en_locale` and translate.
2. In `src/i18n/text.blood`, add the language to `Lang` and `LANGS`, and a branch in `Lang.locale` and `Lang.tr`.
3. `blood check` points out any untranslated text.

New texts are added to `Text` in `text.blood`; the compiler then asks for the translation in every language.
Views don't write sentences: they ask for `a.t(.SomeText)`.

## License

Menura is free software: you can redistribute it and/or modify it under the terms of the
[GNU General Public License](COPYING) as published by the Free Software Foundation, either version 3 or,
at your option, any later version (`GPL-3.0-or-later`). The metadata in
`data/mx.artifacts.Menura.metainfo.xml` is in the public domain (`CC0-1.0`).
