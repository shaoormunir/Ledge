#!/bin/bash
# Package a separate, ad-hoc signed development copy for the current Mac.
set -euo pipefail
src=${1:?Supply the built Development/iTerm2.app}
out=${2:?Supply the destination directory}/iTerm2\ Dropdown.app
[[ -x "$src/Contents/MacOS/iTerm2" && ! -e "$out" ]] || {
    echo "Expected an iTerm2 development build and an unused destination." >&2
    exit 1
}
# Finder metadata and resource forks on a local build break strict signing.
ditto --norsrc "$src" "$out"
plist="$out/Contents/Info.plist"
plutil -replace CFBundleIdentifier -string org.shaoormunir.iterm2.dropdown "$plist"
plutil -replace CFBundleName -string "iTerm2 Dropdown" "$plist"
plutil -replace CFBundleDisplayName -string "iTerm2 Dropdown" "$plist"
plutil -replace SUEnableAutomaticChecks -bool NO "$plist"
# Leave URL handlers and document associations to the installed release.
for key in CFBundleURLTypes CFBundleDocumentTypes; do
    plutil -remove "$key" "$plist" || true
done
# Some synced folders add FinderInfo back to nested bundles during copying.
xattr -rd com.apple.FinderInfo "$out" 2>/dev/null || true
codesign --force --deep --sign - --timestamp=none "$out"
codesign --verify --deep --strict "$out"
