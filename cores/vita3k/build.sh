#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Runs in the core's source tree; puts the library in $OUT.
#
# As the core's own CI builds it on Ubuntu 24.04: Vita3K is C++23, which
# clang 18 can't build, so clang 20 comes from apt.llvm.org; Boost is built
# from its submodule. The core opens no window (no X11 or Wayland), and
# carries its support files (data, shaders) inside, unpacked on first start.
set -euo pipefail

if [ "${EMUJI_PLATFORM:-linux}" = windows ]; then
  # Windows, as the core's own CI: MSVC, the libraries from vcpkg (static,
  # dynamic C runtime: the Visual C++ runtime ships with Emuji), Windows'
  # CMake (MSYS2's /usr/bin/link would shadow MSVC's linker otherwise).
  cmake="/c/Program Files/CMake/bin/cmake.exe"
  link="$(dirname "$(command -v cl)")/link.exe"
  export VCPKG_MAX_CONCURRENCY=2
  "$cmake" --preset windows-ninja -DBUILD_LIBRETRO=ON -DCMAKE_LINKER="$(cygpath -m "$link")" \
    -DCMAKE_TOOLCHAIN_FILE="$(cygpath -m "$VCPKG_INSTALLATION_ROOT")/scripts/buildsystems/vcpkg.cmake" \
    -DVCPKG_TARGET_TRIPLET=x64-windows-static-md -DPERL_EXECUTABLE=C:/Strawberry/perl/bin/perl.exe
  "$cmake" --build build/windows-ninja --config Release --target vita3k_libretro
  cp "$(find build/windows-ninja -name vita3k_libretro.dll | grep -i release | head -1)" "$OUT/"
  exit 0
fi

if ! command -v clang++-20 >/dev/null; then
  sudo apt-get install -y -qq lld lsb-release software-properties-common gnupg libdbus-1-dev wget
  wget -qO /tmp/llvm.sh https://apt.llvm.org/llvm.sh
  sudo bash /tmp/llvm.sh 20
fi
export CC=clang-20 CXX=clang++-20
cmake --preset linux-ninja-clang -DCMAKE_C_COMPILER=clang-20 -DCMAKE_CXX_COMPILER=clang++-20 \
  -DBUILD_LIBRETRO=ON -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
  -DCMAKE_LINKER_TYPE=LLD -DCMAKE_SHARED_LINKER_FLAGS=-Wl,-Bsymbolic -DVITA3K_FORCE_CUSTOM_BOOST=ON
cmake --build build/linux-ninja-clang --config Release --target vita3k_libretro -j"$JOBS"
cp "$(find build/linux-ninja-clang -name vita3k_libretro.so | head -1)" "$OUT/"
