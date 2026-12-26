# emuji-cores

The emulators [Emuji](https://github.com/giorgiopasq/emuji) downloads.

Emuji doesn't take emulators from nightly builds: every one comes from here,
built by CI from an exact, pinned source commit, tested in Emuji before its
version is raised, and checked by its SHA-256 when Emuji downloads it.

| Emulator | Systems | Source | License |
|---|---|---|---|
| mGBA 0.10.5 | Game Boy, Game Boy Color, Game Boy Advance | [mgba-emu/mgba](https://github.com/mgba-emu/mgba) | MPL-2.0 |
| Mesen 0.9.9 | NES | [libretro/Mesen](https://github.com/libretro/Mesen) | GPL-3.0+ |
| bsnes 115 (two patches of ours) | SNES | [libretro/bsnes-libretro](https://github.com/libretro/bsnes-libretro) | GPL-3.0+ |
| melonDS DS 1.4.0 | Nintendo DS | [JesseTG/melonds-ds](https://github.com/JesseTG/melonds-ds) | GPL-3.0+ |
| SwanStation | PlayStation | [libretro/swanstation](https://github.com/libretro/swanstation) | GPL-3.0+ |
| PPSSPP 2.0 | PlayStation Portable | [hrydgard/ppsspp](https://github.com/hrydgard/ppsspp) | GPL-2.0+ |
| LRPS2 | PlayStation 2 | [libretro/ps2](https://github.com/libretro/ps2) | GPL-3.0+ |
| Mupen64Plus-Next | Nintendo 64 (GLideN64 only) | [libretro/mupen64plus-libretro-nx](https://github.com/libretro/mupen64plus-libretro-nx) | GPL-2.0+ |
| Dolphin | GameCube, Wii | [libretro/dolphin](https://github.com/libretro/dolphin) | GPL-2.0+ |
| RPCS3 (experimental) | PlayStation 3 | [WizzardSK/rpcs3-libretro](https://github.com/WizzardSK/rpcs3-libretro) | GPL-2.0 |
| Vita3K (experimental) | PlayStation Vita | [WizzardSK/vita3k-libretro](https://github.com/WizzardSK/vita3k-libretro) | GPL-2.0 |

## What is here, what never is

- **Here:** emulator builds, their **complete source** (the `-src.tar.xz` next
  to every build, as the GPL requires), and free support files the
  emulators need (PPSSPP's fonts and compatibility table, Dolphin's Sys folder).
- **Also here:** `covers/fixes.json`, the box art that
  [libretro-thumbnails](https://github.com/libretro-thumbnails) has wrong and
  which edition's box Emuji uses instead. Names only: no images. Emuji
  downloads it at most once a day, so a fix needs no new release.
- **Never here:** BIOS files, console firmware, encryption keys, games,
  cover images.
  Firmware that the console maker distributes for free (PS3, PS Vita) is
  downloaded by Emuji from the maker's own site; BIOS files are dumped by
  the user from their own console.

## How it works

- `cores.json`: what to build — source repository, pinned commit, version,
  licence, the library produced, optional support files.
- `cores/<id>/build.sh`: how to build it, run inside its source tree.
- `scripts/build-core.sh <id>`: fetches the source (and only the
  submodules the build uses), archives it, builds, checks that the library
  only needs libraries any desktop Ubuntu 24.04 has, zips it and writes its
  index entry. Run it locally to reproduce a build.
- `.github/workflows/build.yml`: on a change to `cores.json`, builds the
  cores whose commit changed (compared with the published `index.json`),
  publishes each build as a new release `<id>-<version>-b<run>`, then
  updates `index.json`. Releases are never modified: builds are not
  bit-for-bit reproducible, so a rebuild is always a new release and the
  checksums in `index.json` always match the files. Manual run ("Run
  workflow") rebuilds the cores you name, or `all`.
- `index.json`: what Emuji reads — URL, SHA-256 and size of every core,
  its source and support files.

Builds run on Ubuntu 24.04 (the base of TUXEDO OS and KDE neon), x86_64.

## Licence

The build scripts are GPL-3.0-or-later. Each emulator keeps its own licence
(table above), and all of them are free software. SNES was Snes9x until
December 2026: its licence forbids commercial use, so bsnes took its place.

bsnes is built as `bsnes_emuji`, with two changes (`cores/bsnes_emuji/patches`):
battery saves go through the frontend (saves made with Snes9x keep working),
and save states of SA-1 and SuperFX games always stop between two
instructions (upstream's faster way could lose one, and break the state).
