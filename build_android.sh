#!/usr/bin/env bash
# Локальная тестовая сборка, только со стандартной отладочной подписью.
set -euo pipefail
cd "$(dirname "$0")"
: "${ANDROID_HOME:?Укажите путь к Android SDK в ANDROID_HOME}"
: "${JAVA_HOME:?Укажите путь к JDK в JAVA_HOME}"
mkdir -p build/android build/windows
touch build/.gdignore
godot --headless -s tests/notices.gd
cp build/windows/GODOT-LICENSES.txt build/android/
cp OPEN-SANS-LICENSE.txt ASSETS.md build/android/
apk=build/android/Ryabina-16.2-test.apk
godot --headless --export-debug Android "$apk" 2>&1 | tee build/android-export.log
if grep -Eq 'SCRIPT ERROR:|^ERROR:|Parse Error:' build/android-export.log; then exit 1; fi
test -s "$apk"
unzip -tq "$apk"
unzip -Z1 "$apk" > build/apk-files.txt
grep -q '^lib/arm64-v8a/libgodot_android.so$' build/apk-files.txt
grep -q '^assets/main.tscn' build/apk-files.txt
if grep -Eq '^assets/(releases|screenshots|tests|tools)/' build/apk-files.txt; then exit 1; fi
tools="$(find "$ANDROID_HOME/build-tools" -name apksigner | sort -V | tail -1)"
"$tools" verify --verbose "$apk"
"$(dirname "$tools")/aapt" dump badging "$apk" | head -n 12 || true
sha256sum "$apk"
