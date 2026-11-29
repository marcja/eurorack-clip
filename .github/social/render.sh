#!/bin/zsh
# Renders the GitHub social preview card to .github/social/social-preview.png.
# Upload it by hand afterwards (Settings -> General -> Social preview); GitHub
# has no API for it.
#
# Needs: openscad (the snapshot cask CI pins), Google Chrome, python3, and
# macOS sips for the downscale. Run from anywhere:
#   .github/social/render.sh                 # the card
#   .github/social/render.sh "cd=300&el=20"  # try other camera/light values (see D in scene.html)
#
# The clips are set here as clip:HP; the scene lays them out in this order,
# first nearest the camera.
set -euo pipefail

CLIPS=(hook:8 bridge:8 bridge:10 bridge:12 bridge:16)
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"

here=${0:A:h}
repo=${here:h:h}
work=$(mktemp -d)
trap 'kill ${server:-} 2>/dev/null; rm -rf "$work"' EXIT

i=0
for spec in $CLIPS; do
  clip=${spec%%:*} hp=${spec#*:}
  openscad -D "clip=\"$clip\"" -D hp=$hp -o "$work/c$i.stl" "$repo/eurorack_clip.scad" 2>/dev/null
  i=$((i + 1))
done
cp "$here/scene.html" "$work/"

port=$(python3 -c 'import socket; s=socket.socket(); s.bind(("",0)); print(s.getsockname()[1])')
python3 -m http.server $port --directory "$work" >/dev/null 2>&1 &
server=$!
until curl -s "localhost:$port" >/dev/null; do sleep 0.2; done

query="n=$i${1:+&$1}"
# Render at 2x and downscale: smoother edges and shadows than the renderer's own AA.
"$CHROME" --headless=new --hide-scrollbars --window-size=1280,640 \
  --force-device-scale-factor=2 --virtual-time-budget=20000 \
  --run-all-compositor-stages-before-draw --user-data-dir="$work/chrome" \
  --screenshot="$work/card2x.png" "http://localhost:$port/scene.html?$query" 2>/dev/null
sips -z 640 1280 "$work/card2x.png" --out "$here/social-preview.png" >/dev/null

echo "wrote $here/social-preview.png ($(( $(stat -f%z "$here/social-preview.png") / 1024 )) KB)"
