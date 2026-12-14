#!/bin/bash
# Recompile the upstream macOS icon and existing asset catalog with the Ledge palette.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
palette=${2:-"$root/images/AppIcon/Ledge.json"}
out=${1:?Supply a destination directory for the compiled assets}
mkdir -p "$out"
out=$(cd "$out" && pwd -P)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
ditto --norsrc "$root/images/AppIcon/iTerm2 App Icon for Release.icon" "$tmp/LedgeArrow.icon"
cp "$root/images/AppIcon/LedgeCursor.svg" "$tmp/LedgeArrow.icon/Assets/cursor.svg"
python3 - "$tmp/LedgeArrow.icon/icon.json" "$palette" <<'PY'
import json,sys
from pathlib import Path
path=Path(sys.argv[1])
icon=json.loads(path.read_text())
palette=json.loads(Path(sys.argv[2]).read_text())

def color(key):
    channels=bytes.fromhex(palette[key].removeprefix("#"))
    assert len(channels)==3
    return "display-p3:" + ",".join(f"{v/255:.5f}" for v in channels) + ",1.00000"

def gradient(top, bottom):
    return {"linear-gradient":[color(top),color(bottom)]}

# Preserve the upstream bezel, dollar sign, mask and alternate tinted appearances.
icon["fill"]=gradient("top","bottom")
for layer in icon["groups"][0]["layers"]:
    name=layer["image-name"].split("@")[0]
    if name=="cursor":
        layer["image-name"]="cursor.svg"
        layer["position"]={"scale":1,"translation-in-points":[0,0]}
    if name in ("cursor","dollar"):
        layer["fill"]=gradient(name+"Top",name+"Bottom")
path.write_text(json.dumps(icon))
PY
xcrun actool "$tmp/LedgeArrow.icon" "$root/MenuTips.xcassets" --compile "$out" \
    --output-format human-readable-text --output-partial-info-plist "$tmp/asset.plist" --app-icon LedgeArrow \
    --enable-on-demand-resources NO --development-region en --target-device mac \
    --minimum-deployment-target 13.0 --platform macosx
test -s "$out/LedgeArrow.icns" && test -s "$out/Assets.car" || exit 1
