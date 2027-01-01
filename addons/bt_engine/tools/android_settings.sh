#!/usr/bin/env bash
# Point Godot at the runner's Android SDK and make a throwaway debug key.
set -euo pipefail
C="$HOME/.config/godot"; mkdir -p "$C"; K="$HOME/debug.keystore"
[ -f "$K" ] || keytool -genkeypair -keystore "$K" -storepass android -keypass android -alias androiddebugkey -keyalg RSA -validity 10000 -dname "CN=Android Debug" 2>/dev/null
cat > "$C/editor_settings-4.7.tres" <<S
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/java_sdk_path = "${JAVA_HOME_17_X64:-$JAVA_HOME}"
export/android/android_sdk_path = "$ANDROID_HOME"
export/android/debug_keystore = "$K"
export/android/debug_keystore_user = "androiddebugkey"
export/android/debug_keystore_pass = "android"
S
