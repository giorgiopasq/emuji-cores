#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# check-deps-windows.sh <library.dll>
# A downloaded core must load on any Windows 10/11: only Windows' own DLLs
# (and the Vulkan loader the graphics driver installs); the C and C++
# runtimes of MinGW must be linked in. MSVC builds may use the Visual C++
# runtime: Emuji's Windows package carries it beside emuji.exe.
set -euo pipefail
allowed='^(kernel32|user32|gdi32|advapi32|shell32|shlwapi|ole32|oleaut32|ws2_32|wsock32|winmm|version|setupapi|imm32|comdlg32|comctl32|bcrypt|crypt32|secur32|ncrypt|dbghelp|iphlpapi|dnsapi|userenv|hid|xinput1_4|xinput9_1_0|dinput8|dsound|d3d9|d3d11|d3d12|dxgi|d3dcompiler_47|opengl32|glu32|vulkan-1|ntdll|powrprof|cfgmgr32|winhttp|wininet|mf|mfplat|mfreadwrite|mfuuid|avrt|ksuser|propsys|dwmapi|uxtheme|pdh|psapi|rpcrt4|netapi32|mpr|normaliz|shcore|wtsapi32|dwrite|d2d1|windowscodecs|xaudio2_9|mmdevapi|winusb|msvcrt|ucrtbase|vcruntime140|vcruntime140_1|msvcp140|msvcp140_1|msvcp140_2|msvcp140_atomic_wait|concrt140|api-ms-win-[a-z0-9-]+)\.dll$'
names=$(objdump -p "$1" | awk '/DLL Name:/ {print tolower($3)}')
bad=$(echo "$names" | grep -Ev "$allowed" || true)
if [ -n "$bad" ]; then
  echo "$1 needs DLLs Windows doesn't have:" >&2
  echo "$bad" >&2
  exit 1
fi
echo "dependencies ok: $(echo $names)"
