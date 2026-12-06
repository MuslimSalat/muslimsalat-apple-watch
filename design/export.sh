#!/bin/zsh
# Renders every board to docs/design/<Board>.png with headless Chrome and reports overflow.
setopt no_unset
cd "${0:A:h}/.."
OUT=$(mktemp -d)
python3 -B design/gen.py "$OUT"
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
FLAGS=(--headless --disable-gpu --allow-file-access-from-files --virtual-time-budget=8000)
mkdir -p docs/design
for f in "$OUT"/preview/*.html; do
  n=${f:t:r}
  size=$(python3 -I -c 'import json,sys;b=json.load(open(sys.argv[1]))["boards"][sys.argv[2]];print(str(b["w"])+","+str(b["h"]))' "$OUT/project/canvas.json" "$n.dc.html")
  report=$("$CHROME" $FLAGS --window-size=1280,900 --dump-dom "file://$f" 2>/dev/null | grep -o '<title>CHECK[^<]*' | head -1)
  "$CHROME" $FLAGS --hide-scrollbars --window-size=$size --screenshot="$PWD/docs/design/$n.png" "file://$f" >/dev/null 2>&1
  echo "$n $size ${report#<title>}"
done
