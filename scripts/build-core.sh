#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# build-core.sh <id> [workdir]          EMUJI_PLATFORM=linux (default) or windows
# Fetches the exact source listed in cores.json, archives it (the GPL asks us
# to publish the source of every binary we distribute), builds the core with
# cores/<id>/build.sh, checks its library dependencies and writes:
#   <workdir>/<id>/out/<library>.zip          the core
#   <workdir>/<id>/out/<id>-<version>-src.tar.xz  its complete source
#   <workdir>/<id>/out/<extra assets>         e.g. PPSSPP.zip
#   <workdir>/<id>/out/<id>.json              index fragment (sha256, sizes)
set -euo pipefail

id="$1"
root="$(cd "$(dirname "$0")/.." && pwd)"
work="$(mkdir -p "${2:-$root/work}" && cd "${2:-$root/work}" && pwd)"
jobs="${JOBS:-$(nproc)}"

field() { python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["cores"].get(sys.argv[2], {}).get(sys.argv[3], ""))' "$root/cores.json" "$id" "$1"; }
source_url="$(field source)"
commit="$(field commit)"
version="$(field version)"
library="$(field library)"
[ -n "$commit" ] || { echo "unknown core: $id" >&2; exit 1; }

# EMUJI_PLATFORM, not PLATFORM: Visual Studio's environment sets Platform=x64,
# and Windows' variable names ignore case.
# Windows (MSYS2 UCRT64): the same recipe makes <name>_libretro.dll; the C
# and C++ runtimes are linked in, so the DLL needs only Windows' own.
platform="${EMUJI_PLATFORM:-linux}"
export EMUJI_PLATFORM="$platform"
if [ "$platform" = windows ]; then
  library="${library%.so}.dll"
  export EXT=dll
  if [ "${TOOLCHAIN:-}" = msvc ]; then
    # Visual Studio's compiler and linker, and Windows' CMake, ahead of
    # MSYS2's (whose /usr/bin/link is not a linker).
    export PATH="$(dirname "$(command -v cl)"):/c/Program Files/CMake/bin:$PATH"
    export CC=cl CXX=cl
  else
    export LDFLAGS="${LDFLAGS:-} -static"
  fi
  # MSYS2's CMake 4 refuses projects that still ask for CMake 2.x policies.
  export CMAKE_POLICY_VERSION_MINIMUM=3.5
else
  export EXT=so
fi

dir="$work/$id"
src="$dir/src"
out="$dir/out"
rm -rf "$dir"
mkdir -p "$src" "$out"

echo "::group::source $source_url @ $commit"
git -C "$src" init -q
git -C "$src" remote add origin "$source_url"
git -C "$src" fetch -q --depth 1 origin "$commit"
git -C "$src" -c advice.detachedHead=false checkout -q FETCH_HEAD
# Submodules at the commits the source pins ("submodules" in cores.json:
# "all" by default, "none", or a list of paths the libretro build uses), so
# the source archive holds exactly what the binary is built from. Shallow
# first; a pinned commit that isn't a branch tip needs that submodule's history.
submodules="$(field submodules)"
case "$submodules" in
  none) ;;
  ""|all) git -C "$src" submodule update --init --recursive --depth 1 \
            || git -C "$src" submodule update --init --recursive ;;
  *) paths=$(python3 -c 'import sys,ast; print(" ".join(ast.literal_eval(sys.argv[1])))' "$submodules")
     git -C "$src" submodule update --init --recursive --depth 1 -- $paths \
       || git -C "$src" submodule update --init --recursive -- $paths ;;
esac
echo "::endgroup::"

# Our changes to the source (cores/<id>/patches/*.patch, in order), applied
# before the archive, so the published source is the one the binary is
# built from.
if compgen -G "$root/cores/$id/patches/*.patch" >/dev/null; then
  echo "::group::patches"
  for p in "$root/cores/$id/patches/"*.patch; do
    echo "applying $(basename "$p")"
    git -C "$src" apply --whitespace=nowarn "$p"
  done
  echo "::endgroup::"
fi

# Files of the source we neither build nor publish ("remove" in cores.json):
# data that is not the emulator's to give away (a console's keys), dropped
# before the archive and the build, so neither carries it.
remove="$(field remove)"
if [ -n "$remove" ]; then
  echo "::group::remove"
  for f in $(python3 -c 'import sys,ast; print(" ".join(ast.literal_eval(sys.argv[1])))' "$remove"); do
    [ -e "$src/$f" ] || { echo "remove: $f is not in the source (update cores.json)" >&2; exit 1; }
    echo "removing $f"
    rm -rf "${src:?}/$f"
  done
  echo "::endgroup::"
fi

echo "::group::source archive"
tarball="$id-$version-src.tar.xz"
tar --exclude-vcs -C "$dir" -cf - src | xz -T0 -6 > "$out/$tarball"
echo "::endgroup::"

echo "::group::build"
( cd "$src" && OUT="$out" JOBS="$jobs" bash "$root/cores/$id/build.sh" )
echo "::endgroup::"

[ -f "$out/$library" ] || { echo "build did not produce $library" >&2; exit 1; }
# MSVC builds carry no debug information in Release (binutils' strip is for GCC/Clang ones).
[ "${TOOLCHAIN:-}" = msvc ] || strip --strip-unneeded "$out/$library"
if [ "$platform" = windows ]; then
  "$root/scripts/check-deps-windows.sh" "$out/$library"
else
  "$root/scripts/check-deps.sh" "$out/$library"
fi
( cd "$out" && rm -f "$library.zip" && zip -q -9 "$library.zip" "$library" && rm "$library" )

# The fragment's name tells the platforms apart (both are merged in one place).
fragment="$out/$id.json"
[ "$platform" = windows ] && fragment="$out/$id-windows.json"
python3 "$root/scripts/fragment.py" "$root/cores.json" "$id" "$out" > "$fragment"
cat "$fragment"
