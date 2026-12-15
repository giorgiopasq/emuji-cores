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

if [ "${EMUJI_PLATFORM:-linux}" = windows ]; then
  # Windows, as the core's own CI builds it: MSYS2 CLANG64, LLVM linked
  # statically, a static FFmpeg built here, libc++ and the other runtimes
  # linked in (their .a copied over the import libraries).
  ffmpeg="$(cygpath -m "$PWD")/ffmpeg-static"
  git clone --quiet --depth 1 -b release/7.1 https://github.com/FFmpeg/FFmpeg.git ffmpeg-src
  ( cd ffmpeg-src && ./configure --prefix="$ffmpeg" --cc=clang --cxx=clang++ \
      --enable-static --disable-shared --disable-autodetect --disable-programs --disable-doc \
      --disable-avdevice --disable-network && make -j"$JOBS" && make install )
  rm -rf ffmpeg-src
  libs="$(PKG_CONFIG_PATH= PKG_CONFIG_LIBDIR="$(cygpath -u "$ffmpeg")/lib/pkgconfig" \
    pkg-config --static --libs libavformat libavcodec libswscale libswresample libavutil | tr ' ' ';')"
  for lib in z zstd c++ unwind winpthread pthread; do
    cp "/clang64/lib/lib${lib}.a" "/clang64/lib/lib${lib}.dll.a"
  done
  unset LDFLAGS # clang + lld here, flags below
  flag="-fuse-ld=lld"
  CC=clang CXX=clang++ cmake -S . -B build -G Ninja \
    -DBUILD_LIBRETRO_CORE_ONLY=ON -DCMAKE_BUILD_TYPE=Release -DCMAKE_PREFIX_PATH=/clang64 \
    -DUSE_NATIVE_INSTRUCTIONS=OFF -DUSE_PRECOMPILED_HEADERS=OFF \
    -DCMAKE_EXE_LINKER_FLAGS="$flag" -DCMAKE_MODULE_LINKER_FLAGS="$flag" -DCMAKE_SHARED_LINKER_FLAGS="$flag" \
    -DCMAKE_AR=llvm-ar -DCMAKE_RANLIB=llvm-ranlib \
    -DUSE_SYSTEM_CURL=OFF -DCURL_BROTLI=OFF -DCURL_ZSTD=OFF -DUSE_NGHTTP2=OFF \
    -Dprotobuf_FORCE_FETCH_DEPENDENCIES=ON -DUSE_FAUDIO=OFF -DUSE_SDL=OFF \
    -DUSE_SYSTEM_FFMPEG=ON -DFFMPEG_INCLUDE_DIR="$ffmpeg/include" -DFFMPEG_LIBRARIES="$libs" \
    -DUSE_SYSTEM_OPENCV=ON -DUSE_SYSTEM_OPENAL=OFF -DUSE_DISCORD_RPC=OFF -DUSE_LTO=OFF \
    -DOpenGL_GL_PREFERENCE=LEGACY -DWITH_LLVM=ON -DLLVM_DIR=/clang64/lib/cmake/llvm \
    -DVulkan_LIBRARY=/clang64/lib/libvulkan-1.dll.a -DSTATIC_LINK_LLVM=ON
  ninja -C build -j"$JOBS" rpcs3_libretro
  cp "$(find build -name rpcs3_libretro.dll | head -1)" "$OUT/"
  exit 0
fi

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
