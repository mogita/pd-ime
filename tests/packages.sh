#!/bin/sh
# Builds a game for each language and looks at what the compiler put in: the keyboard, that language, its table, and its font, nothing else.
set -eu
work=build/packages
rm -rf "$work"
for language in $(cd pd-ime && ls *.lua | sed 's/\.lua$//' | grep -v '^keyboard$'); do
	source=pd-ime/$language.lua
	font=$(sed -n 's/^	id = "\(.*\)",$/\1/p' "$source")
	mkdir -p "$work/$language"
	printf 'name=test\nbundleID=com.mogita.pd-ime.test\nversion=1\nbuildNumber=1\n' > "$work/$language/pdxinfo"
	printf 'import "pd-ime/%s"\nimport "pd-ime/fonts/%s"\nfunction playdate.update() end\n' "$language" "$font" > "$work/$language/main.lua"
	eval "$PDC" -I . "$work/$language" "$work/$language.pdx"
	wanted=$(
		printf 'code:pd-ime/%s\n' keyboard "$language" "fonts/$font"
		echo "font:pd-ime/fonts/$font"
		sed -n 's|.*import "\(pd-ime/data/[^"]*\)".*|code:\1|p' "$source"
	)
	shipped=$($LUA tests/packed.lua "$work/$language.pdx/main.pdz" | grep ':pd-ime/')
	if [ "$(echo "$wanted" | sort)" != "$(echo "$shipped" | sort)" ]; then echo "$language should ship:" $wanted; echo "but ships:" $shipped; exit 1; fi
	[ "$(find "$work/$language.pdx" -type f | wc -l)" -eq 2 ] || { echo "$language ships loose files:"; find "$work/$language.pdx" -type f; exit 1; }
	echo "$language: $(($(wc -c < "$work/$language.pdx/main.pdz") / 1024)) KB:" $shipped
done
