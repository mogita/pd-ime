#!/bin/sh
# Uses every download like a developer: unzip it into the source folder of an empty game, import what is in it, and build without any flag.
set -eu
work=build/zips
rm -rf "$work"

# complete <game> <licenses>: fails if a file ships that nothing imports, or a license does not
complete() {
	loose=$(find "$1" -type f ! -name main.pdz ! -name pdxinfo ! -path '*/pd-ime/licenses/*.txt')
	[ -z "$loose" ] || { echo "$1 ships files that nothing imports:" $loose; exit 1; }
	diff -r "$2" "$1/pd-ime/licenses" || { echo "$1 lacks a license"; exit 1; }
}

for zip in build/release/pd-ime-*.zip; do
	name=$(basename "$zip" .zip)
	case $name in pd-ime-example.pdx | pd-ime-love) continue ;; esac
	source=$work/$name/source
	mkdir -p "$source"
	unzip -q "$zip" -d "$source"
	printf 'name=test\nbundleID=com.mogita.pd-ime.test\nversion=1\nbuildNumber=1\n' > "$source/pdxinfo"
	(cd "$source" && for file in $(grep -l '^PdIme\.addMethod(' pd-ime/*.lua) pd-ime/fonts/*.lua; do echo "import \"${file%.lua}\""; done; echo 'function playdate.update() end') > "$source/main.lua"
	eval "$PDC" "$source" "$work/$name.pdx"
	shipped=$($LUA tests/packed.lua "$work/$name.pdx/main.pdz" | grep ':pd-ime/')
	if echo "$shipped" | grep '^other:'; then echo "$name has a font without its characters"; exit 1; fi
	for table in "$source"/pd-ime/data/*.lua; do
		[ ! -e "$table" ] || grep -q "pd-ime/data/$(basename "$table")" "$source"/pd-ime/licenses/*.txt || { echo "$name has no license for $(basename "$table")"; exit 1; }
	done
	[ -e "$source/pd-ime/licenses/pd-ime.txt" ] && [ -e "$source/pd-ime/licenses/fusion-pixel.txt" ] || { echo "$name lacks a license"; exit 1; }
	complete "$work/$name.pdx" "$source/pd-ime/licenses"
	echo "$name: $(($(wc -c < "$zip") / 1024)) KB to download, $(($(find "$work/$name.pdx" -type f -exec cat {} + | wc -c) / 1024)) KB in the game"
	[ "$name" = pd-ime-all ] || unzip -qo "$zip" -d "$work/merged"
done
# Every file of the library is in the zip with all languages, except the one for LÖVE, which has its own. The other zips merge into the same.
unzip -p build/release/pd-ime-love.zip pd-ime/love.lua | cmp - pd-ime/love.lua
[ ! -e "$work/pd-ime-all/source/pd-ime/love.lua" ] || { echo "The file for LÖVE is in a download for Playdate games"; exit 1; }
diff -r -x licenses -x .DS_Store -x love.lua pd-ime "$work/pd-ime-all/source/pd-ime"
diff -r "$work/merged/pd-ime" "$work/pd-ime-all/source/pd-ime"
# The example is a finished game with every font and table, so it has to carry their licenses.
unzip -q build/release/pd-ime-example.pdx.zip -d "$work"
complete "$work/pd-ime-example.pdx" "$work/pd-ime-all/source/pd-ime/licenses"
sh tools/notes.sh > /dev/null
