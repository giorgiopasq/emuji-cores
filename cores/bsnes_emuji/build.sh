#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Runs in the core's source tree; puts the library (and any extra files) in $OUT.
# Named bsnes_emuji: a distribution's bsnes keeps battery saves in a file of
# its own (see patches/), so it must not be taken for this one.
set -euo pipefail
make -C bsnes target=libretro binary=library build=performance local=false openmp=false \
  platform="$([ "$EMUJI_PLATFORM" = windows ] && echo windows || echo linux)" -j"$JOBS"
cp bsnes/out/bsnes_libretro.$EXT "$OUT/bsnes_emuji_libretro.$EXT"
