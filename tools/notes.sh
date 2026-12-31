#!/bin/sh
# Prints what CHANGELOG.md says about the version in pd-ime/keyboard.lua, or fails if it says nothing.
set -eu
version=$(sed -n 's/^PdIme\.version = "\(.*\)"$/\1/p' pd-ime/keyboard.lua)
notes=$(awk -v heading="## $version" '/^## /{found = $0 == heading; next} found' CHANGELOG.md)
[ -n "$notes" ] || { echo "CHANGELOG.md has no \"## $version\"" >&2; exit 1; }
echo "$notes" | sed '1{/^$/d;}'
