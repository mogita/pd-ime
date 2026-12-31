#!/bin/sh
# Builds a game for each method and looks at what the compiler put in: the keyboard with its words, that method, its table, and its font, nothing else.
set -eu
work=build/packages
rm -rf "$work"
for method in $(cd pd-ime && ls *.lua | sed 's/\.lua$//' | grep -v -e '^keyboard$' -e '^interface$'); do
	source=pd-ime/$method.lua
	font=$(sed -n 's/^	font = "\(.*\)",$/\1/p' "$source")
	mkdir -p "$work/$method"
	printf 'name=test\nbundleID=com.mogita.pd-ime.test\nversion=1\nbuildNumber=1\n' > "$work/$method/pdxinfo"
	printf 'import "pd-ime/%s"\nimport "pd-ime/fonts/%s"\nfunction playdate.update() end\n' "$method" "$font" > "$work/$method/main.lua"
	eval "$PDC" -I . "$work/$method" "$work/$method.pdx"
	wanted=$(
		printf 'code:pd-ime/%s\n' keyboard interface "$method" fonts/interface "fonts/$font"
		printf 'font:pd-ime/fonts/%s\n' interface "$font"
		sed -n 's|.*import "\(pd-ime/data/[^"]*\)".*|code:\1|p' "$source"
	)
	shipped=$($LUA tests/packed.lua "$work/$method.pdx/main.pdz" | grep ':pd-ime/')
	if [ "$(echo "$wanted" | sort -u)" != "$(echo "$shipped" | sort)" ]; then echo "$method should ship:" $wanted; echo "but ships:" $shipped; exit 1; fi
	[ "$(find "$work/$method.pdx" -type f | wc -l)" -eq 2 ] || { echo "$method ships loose files:"; find "$work/$method.pdx" -type f; exit 1; }
	echo "$method: $(($(wc -c < "$work/$method.pdx/main.pdz") / 1024)) KB:" $shipped
done
