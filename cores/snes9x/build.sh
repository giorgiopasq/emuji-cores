#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Runs in the core's source tree; puts the library (and any extra files) in $OUT.
set -euo pipefail
make -C libretro -j"$JOBS" $([ "$EMUJI_PLATFORM" = windows ] && echo platform=win)
cp libretro/snes9x_libretro.$EXT "$OUT/"
