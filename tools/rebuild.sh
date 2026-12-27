#!/usr/bin/env bash
# Build-only GPL tooling stays in a separate checkout outside the Godot project.
set -euo pipefail
cd "$(dirname "$0")/.."
PIN=23d80391600e65627f4f7eb6123853cdbc3cb7b9
work="${BUILD_CACHE:-$HOME/.cache/afterlight-foundry}"
repo="$work/WASD-$PIN"
mkdir -p "$work"
if [[ ! -e "$repo/.git" ]]; then
  git clone --filter=blob:none --no-checkout https://github.com/WASDEngine/WASD-Engine.git "$repo"
  git -C "$repo" sparse-checkout set packages/gamedev/blender/py packages/gamedev/godot/runtime
  git -C "$repo" checkout --detach "$PIN"
fi
test "$(git -C "$repo" rev-parse HEAD)" = "$PIN"
export WASD_BLENDER="$repo/packages/gamedev/blender/py"
export OUTPUT="$PWD/art"
export BLENDS="$work/scenes"
mkdir -p "$BLENDS"
for tool in foundry sectors; do
  blender --background --factory-startup --threads 4 --python-exit-code 1 --python "tools/$tool.py"
done
tar -C "$BLENDS" --exclude='*.blend[0-9]*' -czf "$PWD/source/Foundry.tar.gz" .
python3 tools/patina.py
godot --headless --editor --import
# Godot 4.7.2 does not know this warning suppression used by upstream.
sed 's/"onready_with_cast", //g' "$repo/packages/gamedev/godot/runtime/wasd_check.gd" > "$work/wasd_check47.gd"
scripts=()
for f in game/*.gd ui/*.gd tests/*.gd; do scripts+=("res://$f"); done
godot --headless --script "$work/wasd_check47.gd" -- "${scripts[@]}" | tee "$work/check.log"
test "$(grep -c 'WASD_CHECK .*"loaded":true' "$work/check.log")" = "${#scripts[@]}"
godot --headless --fixed-fps 60 --script tests/verify.gd
