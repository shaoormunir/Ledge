#!/bin/bash
# Package a separate, ad-hoc signed optimized copy for the current Mac.
set -euo pipefail
src=${1:?Supply the built Deployment/iTerm2.app}
out=${2:?Supply the destination directory}/Ledge.app
[[ -x "$src/Contents/MacOS/iTerm2" && ! -e "$out" ]] || {
    echo "Expected an iTerm2 Deployment build and an unused destination." >&2
    exit 1
}
# Finder metadata and resource forks on a local build break strict signing.
ditto --norsrc "$src" "$out"
plist="$out/Contents/Info.plist"
plutil -replace CFBundleIdentifier -string org.shaoormunir.iterm2.dropdown "$plist"
plutil -replace CFBundleName -string "Ledge" "$plist"
plutil -replace CFBundleDisplayName -string "Ledge" "$plist"
# Distinguish this packaging revision from earlier same-day builds in Launch Services.
version=$(plutil -extract CFBundleVersion raw "$plist")
plutil -replace CFBundleVersion -string "$version.2" "$plist"
# Compile the layered macOS icon alongside the existing menu assets.
resources="$out/Contents/Resources"
"$(dirname "$0")/ledge-icon.sh" "$resources"
plutil -replace CFBundleIconFile -string LedgeArrow "$plist"
plutil -replace CFBundleIconName -string LedgeArrow "$plist"
for strings in "$resources"/*.lproj/InfoPlist.strings; do
    [[ -f "$strings" ]] || continue
    plutil -replace CFBundleName -string Ledge "$strings"
    plutil -replace CFBundleDisplayName -string Ledge "$strings"
done
plutil -replace SUEnableAutomaticChecks -bool NO "$plist"
# Keep terminal and iTerm2 file support. Registering capability does not
# choose Ledge as the default. Leave browser and mail URL schemes alone.
python3 - "$plist" <<'PYTHON'
import plistlib, sys
from pathlib import Path
path = Path(sys.argv[1])
info = plistlib.loads(path.read_bytes())
allowed = {"ssh", "telnet", "x-man-page", "iterm2", "gemini", "titan", "whois", "news", "gopher", "nntp", "wais"}
handlers = []
for entry in info.get("CFBundleURLTypes", []):
    schemes = [s for s in entry.get("CFBundleURLSchemes", []) if s in allowed]
    if schemes:
        handlers.append(dict(entry, CFBundleURLSchemes=schemes))
info["CFBundleURLTypes"] = handlers
path.write_bytes(plistlib.dumps(info, fmt=plistlib.FMT_BINARY))
PYTHON
# Some synced folders add FinderInfo back to nested bundles during copying.
xattr -rd com.apple.FinderInfo "$out" 2>/dev/null || true
codesign --force --deep --sign - --timestamp=none "$out"
codesign --verify --deep --strict "$out"
touch "$out"
