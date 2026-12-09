#!/bin/bash
# Renders the theme header scenes (THM-3, designs T01–T08, T19–T22) into assets/themes/{id}-{light|dark}.png
# at 3x (1170 × 750) from docs/design/mockups/src/themes.html?s=scene. Needs Chrome or Edge.
# Usage (from the repo root): tool/themes/render_scenes.sh
set -e
CH="/c/Program Files/Google/Chrome/Application/chrome.exe"
[ -f "$CH" ] || CH="/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe"
ROOT="$(cd "$(dirname "$0")/../.." && pwd -W 2>/dev/null || pwd)"
for spec in ocean:ocean:light ocean:ocean:dark autumn:autumn:light autumn:autumn:dark \
            christmas:christmas:light christmas:christmas:dark sakura:sakura:light sakura:sakura:dark \
            medieval:medieval:light medieval:medieval:dark night:nightSky:dark; do
  IFS=: read -r html id mode <<<"$spec"
  "$CH" --headless=new --hide-scrollbars --window-size=390,250 --force-device-scale-factor=3 \
    --virtual-time-budget=3000 --screenshot="$ROOT/assets/themes/$id-$mode.png" \
    "file:///$ROOT/docs/design/mockups/src/themes.html?s=scene&t=$html&m=$mode" 2>/dev/null
  echo "assets/themes/$id-$mode.png"
done
