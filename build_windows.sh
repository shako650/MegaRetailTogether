#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build/windows
touch build/.gdignore
godot --headless -s tests/notices.gd
godot --headless --export-release "Windows Desktop" build/windows/MegaRetailTogether.exe
test -s build/windows/MegaRetailTogether.exe
test -s build/windows/MegaRetailTogether.pck
test -s build/windows/GODOT-LICENSES.txt
cp START.txt ASSETS.md OPEN-SANS-LICENSE.txt build/windows/
cd build/windows
file MegaRetailTogether.exe | grep -q 'x86-64'
godot --headless --main-pack MegaRetailTogether.pck --quit-after 5 2>&1 | tee ../pack-test.log
if grep -Eq 'SCRIPT ERROR:|^ERROR:|Parse Error:' ../pack-test.log; then exit 1; fi
zip -7 -FS ../Ryabina-16.2-Windows-x64.zip MegaRetailTogether.exe MegaRetailTogether.pck GODOT-LICENSES.txt START.txt ASSETS.md OPEN-SANS-LICENSE.txt
unzip -t ../Ryabina-16.2-Windows-x64.zip
