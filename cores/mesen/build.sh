#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Runs in the core's source tree; puts the library (and any extra files) in $OUT.
set -euo pipefail
make -C Libretro -j"$JOBS"
cp Libretro/mesen_libretro.so "$OUT/"
