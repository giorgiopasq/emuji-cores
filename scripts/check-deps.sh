#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# check-deps.sh <library.so>
# A downloaded core must load on any desktop Ubuntu 24.04 (TUXEDO OS, KDE
# neon...). Allow only libraries every such desktop has, most of which Emuji
# itself (Qt) already requires; anything else must be linked statically or
# turned off in the core's build.sh.
set -euo pipefail
# libudev and libcap: part of every systemd desktop (Dolphin's bundled libusb
# and hidapi use udev). libasound: every desktop with sound (PipeWire and
# PulseAudio need it; RPCS3). libzstd, libssl, libcrypto: required by
# Ubuntu's base system itself (dpkg, systemd, apt; Vita3K).
allowed='^(linux-vdso|ld-linux-x86-64|libc|libm|libmvec|libdl|librt|libpthread|libstdc\+\+|libgcc_s|libz|libpng16|libGL|libGLX|libOpenGL|libEGL|libGLdispatch|libvulkan|libX11|libxcb|libXau|libXdmcp|libbsd|libmd|libudev|libcap|libasound|libzstd|libssl|libcrypto)\.so'
bad=$(ldd "$1" | awk '{print $1}' | sed 's|.*/||' | grep -Ev "$allowed" || true)
if [ -n "$bad" ]; then
  echo "$1 needs libraries a desktop may not have:" >&2
  echo "$bad" >&2
  exit 1
fi
echo "dependencies ok: $(ldd "$1" | awk '{print $1}' | sed 's|.*/||' | tr '\n' ' ')"
