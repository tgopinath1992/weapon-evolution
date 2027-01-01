#!/usr/bin/env bash
# Copy one released engine version into this game and pin it.
#   tools/sync_engine.sh v0.1.0
# Nothing updates by itself: review the diff and run the tests before committing.
set -euo pipefail
tag="${1:?usage: tools/sync_engine.sh <engine tag>}"
root="$(cd "$(dirname "$0")/.." && pwd)"
src="${ENGINE_SOURCE:-https://github.com/tgopinath1992/baniantree-game-engine.git}"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
git clone --quiet --depth 1 --branch "$tag" "$src" "$tmp/engine"
rm -rf "$root/addons/bt_engine"; mkdir -p "$root/addons"
cp -R "$tmp/engine/addons/bt_engine" "$root/addons/bt_engine"
python3 "$root/addons/bt_engine/tools/check_project.py" --write-lock "$tag" "$root"
