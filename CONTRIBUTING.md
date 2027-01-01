# Contributing to Menura

Bug reports, suggestions and pull requests are welcome. By contributing you agree to license your work under the
[GPL-3.0-or-later](COPYING), like the rest of the project.

## Issues

Look first for an [existing issue](https://github.com/artifacts-oss/Menura/issues?q=is%3Aissue). If there is none, open
one with its form:

- **Bug report:** one problem per issue, with the steps to reproduce it. For sound problems, include what the panel
  shows about the signal and the card.
- **Feature request:** the problem first, then the solution you propose.

Before starting a large change, open an issue to agree on the approach.

## Pull requests

1. Create a branch from `main`, named after [Conventional Branch](https://conventionalbranch.org/):
   `feature/gapless-playback`, `bugfix/alsa-resume`.
2. Make the change, with tests if it changes behavior. Keep one topic per pull request.
3. Run `tools/blood.sh check` and `tools/blood.sh test`. CI runs both on every push.
4. Open the pull request against `main` and fill in the template. If it changes the interface, add screenshots.

Commits and the pull request title follow [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/):
`feat: add gapless playback`, `fix(alsa): reopen the card after a suspend`. Mark breaking changes with `!` and a
`BREAKING CHANGE:` footer.

## Standards

- **Interface:** follow the [GNOME Human Interface Guidelines](https://developer.gnome.org/hig/index.html) in layout,
  controls, wording, icons and keyboard shortcuts.
- **Language:** write code, comments, tests, error messages, documentation and commits in English. The exceptions are
  translations and test data that needs another language.

## Building and testing

```sh
tools/blood.sh test     # tests
tools/blood.sh check    # types
tools/blood.sh build --dev -o bin/menura
```

`tools/install-blood.sh` installs the compiler version the project uses in `~/.blood`. `tools/blood.sh` builds
in a Docker container (Debian 12) with the required headers. To build without Docker, install them on the system
(Debian 12, Ubuntu 22.04 or newer) with `sudo sh tools/install-deps.sh`.

## Layout

| Folder | Contents |
|---|---|
| `src/audio` | Format readers (`codec`), output (`alsa`, `kernel`, `realtime`), engine (`engine`), spectrum and signal verdict (`chain`) |
| `src/library` | Songs, tags, covers, scanning and data files |
| `src/subsonic` | Music server: account and request signing (`server`), API (`api`), downloads and their cache (`cache`) |
| `src/app` | Application state and the messages that change it |
| `src/view` | Drawing; it changes nothing, it only sends messages |
| `src/i18n` | Interface texts: one file per language |
| `data` | Icon, desktop entry and metainfo |
| `src/queue.blood` | Playback order |
| `src/jobs.blood` | Background work |
| `src/desktop.blood` | Desktop appearance (portal) and choosing X11 on GNOME |
| `src/main.blood` | Startup: threads, channels and window |

## Adding a format

1. Write a reader in `src/audio/` with `open`, `read` and `seek`, like `wav.blood`. It delivers interleaved,
   left-aligned `i32` samples.
2. Add it to `Codec` and `Decoder` in `codec.blood`. The compiler points out every missing `match`.
3. Add tag reading in `src/library/tags.blood`.

## Adding a language

1. Copy `src/i18n/en.blood` to `src/i18n/xx.blood` (with the ISO 639-1 code), rename `en` and `en_locale` and translate.
2. In `src/i18n/text.blood`, add the language to `Lang` and `LANGS`, and a branch in `Lang.locale` and `Lang.tr`.
3. `blood check` points out any untranslated text.

New texts are added to `Text` in `text.blood`; the compiler then asks for the translation in every language.
Views don't write sentences: they ask for `a.t(.SomeText)`.

## Desktop integration

The application ID is `mx.artifacts.Menura`. The icon follows the
[GNOME app icon guidelines](https://developer.gnome.org/hig/guidelines/app-icons.html): 128 px canvas,
standard palette and a 16 px symbolic version. In the SVG files, comments go inside `<svg>`: that tag has to start
within the first 256 bytes or GTK and GNOME don't recognize the image.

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

## Packages

```sh
tools/package.sh    # leaves the .deb, the .rpm and the AppImage in dist/
docker run --rm -v "$PWD:/menura:ro" debian:12 sh /menura/tools/test-packages.sh
```

`tools/package.sh` always builds in the container, for any x86-64 processor and for glibc 2.35 (Ubuntu 22.04), and fails
if something needs a newer one. The dependencies of the `.deb` and the `.rpm` are in `nfpm.yaml`: when the program
links a new library, add it there. The AppImage bundles by itself what isn't in the
[official excludelist](https://github.com/AppImage/pkg2appimage/blob/master/excludelist).

To publish a version:

1. Set it in `package.blood` and in `VERSION` in `src/view/window.blood`, and add its `<release>`, with the notes, at the
   top of `<releases>` in the metainfo. `tools/check-version.sh` checks that they match.
2. Push the `v` tag, such as `v0.1.0`. GitHub Actions builds and tests the packages, and publishes them in a release
   with those notes.
