#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Runs in the core's source tree; puts the library (and any extra files) in $OUT.
# GLideN64 (OpenGL) only: Emuji offers OpenGL to cores, so the Vulkan
# paraLLEl plugins are left out, and so is Angrylion (licensed separately).
set -euo pipefail
make -j"$JOBS" HAVE_PARALLEL_RDP=0 HAVE_PARALLEL_RSP=0 HAVE_THR_AL=0 $([ "$EMUJI_PLATFORM" = windows ] && echo platform=win WITH_DYNAREC=x86_64 MSYSTEM=MINGW64)
cp mupen64plus_next_libretro.$EXT "$OUT/"
