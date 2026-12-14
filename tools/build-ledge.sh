#!/bin/bash
# Build the native optimized app using iTerm2's Deployment configuration.
set -euo pipefail
cd "$(dirname "$0")/.."
export BUILD_DIR="${BUILD_DIR:-$PWD/tmp/products}"
mkdir -p "$BUILD_DIR"
cp plists/release-iTerm2.plist plists/iTerm2.plist
xcodebuild -scheme iTerm2 -configuration Deployment -destination 'platform=macOS' \
    -skipPackagePluginValidation CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO \
    CODE_SIGNING_ALLOWED=NO ARCHS="$(uname -m)" ONLY_ACTIVE_ARCH=YES \
    SYMROOT="$BUILD_DIR" OBJROOT="$BUILD_DIR/Intermediates-Deployment.noindex" \
    ENABLE_ADDRESS_SANITIZER=NO
