#!/bin/bash
# Renders the theme artwork from the approved designs (docs/design/mockups/src/themes.html, T08–T35):
#   assets/themes/pro-fan.png              Pro screen fan of theme previews (S-70)
#   assets/themes/thumb-{id}.png           Themes grid thumbnails (S-59), bell drawn by the app
#   assets/themes/spot-{id}.png            Theme-of-the-season card backgrounds (S-59, THM-6)
#   assets/themes/icon-{id}.png            App icon choices shown in the app (S-73)
#   android/.../mipmap-xxxhdpi/ic_launcher_{id}_fg.png   launcher icon foregrounds (THM-8)
# Needs Chrome or Edge. Usage (from the repo root): tool/themes/render_assets.sh
set -e
CH="/c/Program Files/Google/Chrome/Application/chrome.exe"
[ -f "$CH" ] || CH="/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe"
ROOT="$(cd "$(dirname "$0")/../.." && pwd -W 2>/dev/null || pwd)"
URL="file:///$ROOT/docs/design/mockups/src/themes.html"
RES="$ROOT/android/app/src/main/res/mipmap-xxxhdpi"
shot() { # out w h scale query
  "$CH" --headless=new --hide-scrollbars --default-background-color=00000000 --window-size="$2,$3" \
    --force-device-scale-factor="$4" --virtual-time-budget=3000 --screenshot="$1" "$URL?$5" 2>/dev/null
  echo "$1"
}
shot "$ROOT/assets/themes/pro-fan.png" 390 250 3 "s=fan"
for t in classic:classic ocean:ocean autumn:autumn christmas:christmas sakura:sakura medieval:medieval night:nightSky; do
  IFS=: read -r html id <<<"$t"
  shot "$ROOT/assets/themes/thumb-$id.png" 174 100 3 "s=thumb&t=$html"
  shot "$ROOT/assets/themes/icon-$id.png" 100 100 3 "s=icon&t=$html"
  [ "$id" = classic ] && continue
  shot "$ROOT/assets/themes/spot-$id.png" 358 168 3 "s=spot&t=$html"
  shot "$RES/ic_launcher_${id,,}_fg.png" 108 108 4 "s=launcher&t=$html"
done
