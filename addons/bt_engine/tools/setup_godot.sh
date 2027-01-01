#!/usr/bin/env bash
# Install Godot and only the export templates we need on a Linux cloud runner.
#   setup_godot.sh            editor only
#   setup_godot.sh templates  editor plus Android and Web templates
set -euo pipefail
V="${GODOT_VERSION:-4.7.2}"; R="https://github.com/godotengine/godot/releases/download/$V-stable"
B="$HOME/godot"; T="$HOME/.local/share/godot/export_templates/$V.stable"; mkdir -p "$B" "$T"
if [ ! -x "$B/godot" ]; then
  curl -fsSL -o /tmp/g.zip "$R/Godot_v$V-stable_linux.x86_64.zip"
  curl -fsSL "$R/SHA512-SUMS.txt" | grep "Godot_v$V-stable_linux.x86_64.zip\$" | sed 's#Godot_v.*#/tmp/g.zip#' | sha512sum -c -
  unzip -qo /tmp/g.zip -d "$B"; mv "$B"/Godot_v*.x86_64 "$B/godot"
fi
[ -n "${GITHUB_PATH:-}" ] && echo "$B" >> "$GITHUB_PATH"
if [ "${1:-}" = templates ] && [ ! -f "$T/version.txt" ]; then
  # The full archive is over 1 GB, so read just these files out of it.
  python3 -m pip install -q --user remotezip==0.12.3 --break-system-packages
  python3 - "$R/Godot_v$V-stable_export_templates.tpz" "$T" <<'P'
import sys, pathlib
from remotezip import RemoteZip
url, out = sys.argv[1], pathlib.Path(sys.argv[2])
with RemoteZip(url) as z:
    for n in ("android_debug.apk", "android_release.apk", "android_source.zip", "web_nothreads_release.zip", "version.txt"):
        (out / n).write_bytes(z.read("templates/" + n)); print("template", n)   # zip CRC is checked by read()
P
fi
