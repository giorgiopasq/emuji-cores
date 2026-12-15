#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Runs in the core's source tree; puts the library (and any extra files) in $OUT.
set -euo pipefail
cmake -B build -DCMAKE_BUILD_TYPE=Release \
  -DBUILD_LIBRETRO=ON -DSKIP_LIBRARY=ON -DBUILD_QT=OFF -DBUILD_SDL=OFF \
  -DBUILD_GL=OFF -DBUILD_GLES2=OFF -DBUILD_GLES3=OFF -DBUILD_TEST=OFF -DBUILD_SUITE=OFF \
  -DBUILD_CINEMA=OFF -DUSE_FFMPEG=OFF -DUSE_MINIZIP=OFF -DUSE_LIBZIP=OFF -DUSE_PNG=OFF \
  -DUSE_SQLITE3=OFF -DUSE_LZMA=OFF -DUSE_ELF=OFF -DUSE_EDITLINE=OFF -DUSE_DISCORD_RPC=OFF \
  -DUSE_EPOXY=OFF -DUSE_LUA=OFF -DUSE_JSON_C=OFF -DENABLE_SCRIPTING=OFF \
  $([ "$EMUJI_PLATFORM" = windows ] && echo -DZLIB_USE_STATIC_LIBS=ON)
cmake --build build -j"$JOBS"
cp "$(find build -name mgba_libretro.$EXT | head -1)" "$OUT/"
