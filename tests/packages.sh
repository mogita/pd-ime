#!/bin/sh
# Builds a game for each language and looks at what the compiler put in: only that language may be there.
set -eu
work=build/packages
rm -rf "$work"
languages=$(cd pd-ime && ls *.lua | sed 's/\.lua$//' | grep -v '^keyboard$')
for language in $languages; do
	mkdir -p "$work/$language"
	printf 'name=test\nbundleID=com.mogita.pd-ime.test\nversion=1\nbuildNumber=1\n' > "$work/$language/pdxinfo"
	printf 'import "pd-ime/%s"\nimport "pd-ime/fonts/%s"\nfunction playdate.update() end\n' "$language" "$language" > "$work/$language/main.lua"
	eval "$PDC" -I . "$work/$language" "$work/$language.pdx"
	files=$($LUA tests/packed.lua "$work/$language.pdx/main.pdz")
	echo "$files" | grep -qx "font:pd-ime/fonts/$language" || { echo "$language: the font is missing"; exit 1; }
	for other in $languages; do
		[ "$other" = "$language" ] && continue
		if echo "$files" | grep -q "$other"; then echo "$language also ships $other:"; echo "$files"; exit 1; fi
	done
	[ "$(find "$work/$language.pdx" -type f | wc -l)" -eq 2 ] || { echo "$language ships loose files:"; find "$work/$language.pdx" -type f; exit 1; }
	echo "$language: $(($(wc -c < "$work/$language.pdx/main.pdz") / 1024)) KB:" $files
done
