#!/bin/sh
# Plays the example from docs/love.md in an empty LÖVE game.
set -eu
work=build/love
rm -rf "$work"
mkdir -p "$work/libs"
cp tests/love/*.lua "$work/"
cp -R pd-ime "$work/pd-ime"
cp -R pd-ime "$work/libs/pd-ime"
sed -i.old 's/^PdIme\.version = .*/PdIme.version = "in libs"/' "$work/libs/pd-ime/keyboard.lua"
awk '/```lua/ && !seen { inside = seen = 1; next } /```/ { inside = 0 } inside' docs/love.md > "$work/game.lua"
# The variable keeps the window from taking the focus on macOS.
SDL_MAC_BACKGROUND_APP=1 "$LOVE" "$work"
