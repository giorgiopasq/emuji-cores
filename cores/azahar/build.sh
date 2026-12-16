#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Runs in the core's source tree; puts the library in $OUT.
#
# As the core's own libretro CI builds it (LTO off), with no keys inside:
# ENABLE_BUILTIN_KEYBLOB=OFF, and the key blob and the console's client
# certificate are removed from the source (see "remove" in cores.json and
# patches/). Games must be decrypted dumps; a user's own keys.txt, in
# <system dir>/azahar-emu/sysdata, is read if present.
set -euo pipefail
opts=(-DENABLE_LIBRETRO=ON -DENABLE_LTO=OFF -DENABLE_BUILTIN_KEYBLOB=OFF -DENABLE_TESTS=OFF
      -DCMAKE_BUILD_TYPE=Release)
# Windows: MSYS2 UCRT64, the same recipe (the core's CI uses MinGW too).
cmake -B build -G Ninja "${opts[@]}"
cmake --build build --target citra_libretro -j"$JOBS"
cp "$(find build -name "azahar_libretro.$EXT" | head -1)" "$OUT/"
