#!/bin/sh
# Packs the downloads into build/release: one zip per language and one with all of them, to unzip into the source folder of a game, and the example game.
# The method files say what belongs together, so a new language needs no change here.
set -eu
out=build/release
rm -rf "$out"
mkdir -p "$out"

# field <name> <method file>...
field() {
	name=$1
	shift
	sed -n "s/^	$name = \"\(.*\)\",\$/\1/p" "$@"
}

# pack <language> <method file>...
pack() {
	zip=pd-ime-$1
	shift
	folder=$out/$zip/pd-ime
	mkdir -p "$folder/fonts" "$folder/licenses"
	cp pd-ime/keyboard.lua pd-ime/interface.lua "$@" "$folder/"
	cp LICENSE "$folder/licenses/pd-ime.txt"
	cp licenses/fusion-pixel.txt "$folder/licenses/"
	for font in interface $(field font "$@"); do cp "pd-ime/fonts/$font.lua" "pd-ime/fonts/$font.fnt" "pd-ime/fonts/$font"-table-*.png "$folder/fonts/"; done
	for table in $(sed -n 's|.*import "\(pd-ime/data/[^"]*\)".*|\1|p' "$@"); do
		mkdir -p "$folder/data"
		cp "$table.lua" "$folder/data/"
		cp $(grep -l "$table\.lua" licenses/*.txt) "$folder/licenses/"
	done
	(cd "$out/$zip" && zip -qrX "../$zip.zip" pd-ime)
	rm -rf "${out:?}/$zip"
}

methods=$(grep -l '^PdIme\.addMethod(' pd-ime/*.lua)
for language in $(field language $methods | sort -u); do
	pack "$(echo "$language" | tr '[:upper:]' '[:lower:]')" $(grep -l "^	language = \"$language\",\$" $methods)
done
pack all $methods

# The example is made from the download, like any other game, so the licenses come with it.
cp -R example/source "$out/example"
unzip -q "$out/pd-ime-all.zip" -d "$out/example"
eval "$PDC" "$out/example" "$out/pd-ime-example.pdx"
(cd "$out" && zip -qrX pd-ime-example.pdx.zip pd-ime-example.pdx)
rm -rf "$out/example" "$out/pd-ime-example.pdx"
