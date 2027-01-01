<h1 align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/banner-dark.svg">
    <img src="docs/banner-light.svg" alt="Menura" width="100%">
  </picture>
</h1>

Hi-fi music player for Linux, written in [Blood](https://github.com/anomalyco/blood). It reads WAV, FLAC and Ogg Vorbis,
hands the samples to ALSA untouched, and shows what happens to the signal all the way to the card.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/screenshot-dark.png">
  <img src="docs/screenshot-light.png" alt="Menura playing a 24-bit, 96 kHz FLAC file: song list, cover and signal details, spectrum and playback controls" width="100%">
</picture>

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

Building needs Docker and the Blood compiler, which `tools/install-blood.sh` installs in `~/.blood`. It can also be done
[without Docker](CONTRIBUTING.md#building-and-testing).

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

With a direct output, Menura has the card to itself: while it plays, other programs that use the same card, such as
the browser, get no sound, and videos may stay stuck loading. Menura releases the card a second after you pause or
stop, and takes it back when you play again; if another program has taken it meanwhile, Menura stays paused and tells
you. The ⓘ button next to the output selector explains this and switches to
the System output. Pick the System output to hear Menura and other programs at the same time.

The badge next to the output selector says whether playback is *bit-perfect*; clicking it explains why. The volume is
digital: only at 100 % are the samples left intact.

### Music server

Menura plays the music on a [Navidrome](https://www.navidrome.org) server, or on another one compatible with the Subsonic
API 1.13 or later. Connect in Preferences → Music server; its songs join the ones in your folders.

- Each song is downloaded whole before it plays, and the next one is prepared meanwhile. WAV, FLAC and Ogg Vorbis arrive
  untouched and can be bit-perfect. For the rest, such as MP3 or AAC, the server converts them to FLAC, and the badge says so.
- The password isn't saved, only a token derived from it. That token is enough to sign in to the server, so the file with it can
  only be read by its owner. To use an API key instead, leave the user name empty.
- An address without a scheme uses HTTPS. The server needs TLS 1.3 and a certificate the system trusts. Blood's TLS library
  is young and hasn't been audited: over the Internet, a VPN is safer. `http://` isn't encrypted.
- If the server doesn't answer, its songs stay in the library, and those already downloaded still play.

### If you hear clicks

In the panel, "Audio thread" should say "Real time". If it says "Normal priority", `rtkit` or
`busctl` is missing, and any program that uses the CPU can cause dropouts. A direct output doesn't depend
on this. If the window also uses a lot of CPU, it is being drawn without the graphics card: check
its driver (after updating the NVIDIA one you have to reboot).

### Saved data

- `~/.config/menura/settings.json`: folders, output, volume, shuffle, repeat, language and style.
- `~/.config/menura/server.json`: address, user and token of the music server. "Disconnect" deletes it,
  along with the downloaded songs.
- `~/.cache/menura/songs`: songs downloaded from the server, up to 2 GiB; the least recently used are deleted first.
- `~/.local/share/menura/library.json`: songs and metadata. It can be deleted: it is rebuilt on the next scan.

`XDG_CONFIG_HOME`, `XDG_CACHE_HOME` and `XDG_DATA_HOME` are honored. It never writes to the music files.

## Contributing

[CONTRIBUTING.md](CONTRIBUTING.md) explains how to report a problem, propose a change, build and test the program, and
package it.

## License

Menura is free software: you can redistribute it and/or modify it under the terms of the
[GNU General Public License](COPYING) as published by the Free Software Foundation, either version 3 or,
at your option, any later version (`GPL-3.0-or-later`). The metadata in
`data/mx.artifacts.Menura.metainfo.xml` is in the public domain (`CC0-1.0`).
