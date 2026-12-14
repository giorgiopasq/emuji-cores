#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Runs in the core's source tree; puts the library (and any extra files) in $OUT.
# Bundled libraries only (USE_SYSTEM_LIBS=OFF), so the core loads on any
# desktop; no X11 input or device database (Emuji gives it input), OpenGL only.
set -euo pipefail
cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DLIBRETRO=ON \
  -DUSE_SYSTEM_LIBS=OFF -DENABLE_HWDB=OFF -DUSE_MGBA=OFF -DENABLE_VULKAN=OFF -DENABLE_X11=OFF
cmake --build build -j"$JOBS"
cp "$(find build -name dolphin_libretro.so | head -1)" "$OUT/"

# Dolphin's Sys folder (game settings, shaders, fonts), laid out as the core
# expects it: <system dir>/dolphin-emu/Sys.
stage="$(mktemp -d)"
mkdir -p "$stage/dolphin-emu"
cp -r Data/Sys "$stage/dolphin-emu/Sys"
( cd "$stage" && zip -q -r -9 "$OUT/Dolphin.zip" dolphin-emu )
rm -rf "$stage"
