#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
build=$(mktemp -d)
trap 'rm -f "$build/dropdown-tests"; rmdir "$build"' EXIT
clang -Wall -Wextra -Werror -fobjc-arc -framework Cocoa -framework QuartzCore \
    tests/dropdown.m -o "$build/dropdown-tests"
"$build/dropdown-tests"
