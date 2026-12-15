#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Runs in the core's source tree; puts the library (and any extra files) in $OUT.
set -euo pipefail
cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DLIBRETRO=ON \
  -DUSE_DISCORD=OFF -DUSE_MINIUPNPC=OFF -DUNITTEST=OFF -DHEADLESS=OFF
cmake --build build -j"$JOBS" --target ppsspp_libretro
cp "$(find build -name ppsspp_libretro.$EXT | head -1)" "$OUT/"

# Support files (firmware fonts, compat.ini...) from the same source tree,
# laid out as the core expects them: <system dir>/PPSSPP/...
stage="$(mktemp -d)"
mkdir -p "$stage/PPSSPP"
cp -r assets/. "$stage/PPSSPP/"
( cd "$stage" && zip -q -r -9 "$OUT/PPSSPP.zip" PPSSPP )
rm -rf "$stage"
