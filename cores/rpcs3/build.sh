#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Runs in the core's source tree; puts the library in $OUT.
#
# Built the way the core's own CI builds it: inside RPCS3's CI image
# (Ubuntu 22.04, clang, a prebuilt LLVM at /opt/llvm linked statically), with
# the same switches as its .ci/build-libretro.sh. Input, audio and windowing
# come from the frontend, so SDL, FAudio, OpenAL, libevdev and Wayland are
# off; curl, wolfSSL and GLEW are linked in, so the core is one file that
# loads on any desktop.
set -euo pipefail
image="rpcs3/rpcs3-ci-jammy:2.1"
docker pull -q "$image"
docker run --rm --user "$(id -u):$(id -g)" -e HOME=/tmp -e JOBS="$JOBS" \
  -v "$PWD:/src" -v "$OUT:/out" -w /src "$image" bash -euo pipefail -c '
    export CC="$CLANG_BINARY" CXX="$CLANGXX_BINARY"
    flag="-fuse-ld=$LLD_BINARY"
    cmake -S . -B build -G Ninja \
      -DCMAKE_BUILD_TYPE=Release \
      -DBUILD_LIBRETRO_CORE_ONLY=ON \
      -DUSE_NATIVE_INSTRUCTIONS=OFF \
      -DUSE_PRECOMPILED_HEADERS=OFF \
      -DCMAKE_EXE_LINKER_FLAGS="$flag" \
      -DCMAKE_MODULE_LINKER_FLAGS="$flag" \
      -DCMAKE_SHARED_LINKER_FLAGS="$flag" \
      -DUSE_SYSTEM_CURL=OFF -DCURL_BROTLI=OFF -DCURL_ZSTD=OFF -DUSE_NGHTTP2=OFF \
      -DUSE_SDL=OFF -DUSE_FAUDIO=OFF -DUSE_LIBEVDEV=OFF \
      -DUSE_SYSTEM_FFMPEG=OFF -DUSE_SYSTEM_OPENCV=ON -DUSE_DISCORD_RPC=OFF \
      -DOpenGL_GL_PREFERENCE=LEGACY \
      -DCMAKE_DISABLE_FIND_PACKAGE_Wayland=ON \
      -DGLEW_USE_STATIC_LIBS=ON \
      -DLLVM_DIR=/opt/llvm/lib/cmake/llvm -DSTATIC_LINK_LLVM=ON
    ninja -C build -j"$JOBS" rpcs3_libretro
    cp build/rpcs3/libretro/rpcs3_libretro.so /out/
  '
