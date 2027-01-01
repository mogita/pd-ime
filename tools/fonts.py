#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.11"
# dependencies = ["pillow>=11"]
# ///
"""Make the default fonts in pd-ime/fonts from Fusion Pixel 12px, one per language with only what that language needs, and one for the keyboard's own words."""
import re

from PIL import Image

import japanese
import traditional
from pinyin import table
from sources import ROOT, fusion_pixel

FONTS = ROOT / "pd-ime/fonts"
CELL_WIDTH, CELL_HEIGHT, BASELINE, COLUMNS = 12, 14, 11, 85
LATIN = "".join(map(chr, range(0x20, 0x7F)))
SIGNS = "·，。、！？：；～…（）《》「」"
# Fusion Pixel has no tone marks of zhuyin. Each starts at the left of its cell, 4 pixels down.
MARKS = {
	"ˊ": ("....#", "...#.", "..#..", ".#...", "#...."),
	"ˇ": ("#.....#", ".#...#.", "..#.#..", "...#..."),
	"ˋ": ("#....", ".#...", "..#..", "...#.", "....#"),
	"˙": ("", "##", "##"),
}


def interface():
	"""What the keyboard says itself: its words, and the names, hints, and marks of all methods. They are in Lua, one field per line."""
	words = (ROOT / "pd-ime/interface.lua").read_text(encoding="utf-8").split("return", 1)[1]
	for path in sorted((ROOT / "pd-ime").glob("*.lua")):
		words += "".join(re.findall(r"^\t(?:key|marks|name|names|hints) = .*", path.read_text(encoding="utf-8"), re.MULTILINE))
	return "".join(character for character in words if character.isprintable())


CHARACTERS = {
	"interface": ("zh_hans", interface),
	"zh-hans": ("zh_hans", lambda: "".join(table().values()) + SIGNS),
	"zh-hant": ("zh_hant", lambda: "".join(syllable + characters for syllable, characters in traditional.tables()[0].items()) + SIGNS),
	"ja": ("ja", lambda: "".join(japanese.kanji().values()) + "".join(map(chr, (*range(0x3041, 0x3097), *range(0x30A1, 0x30F7)))) + "ー・゛゜" + SIGNS),
	"ko": ("ko", lambda: "".join(map(chr, range(0xAC00, 0xD7A4))) + "".join(map(chr, range(0x3131, 0x3164))) + SIGNS),
}


def glyphs(bdf, wanted):
	for block in bdf.split("STARTCHAR ")[1:]:
		character = chr(int(re.search(r"^ENCODING (\d+)", block, re.MULTILINE)[1]))
		if character in wanted:
			width, height, x, y = map(int, re.search(r"^BBX (\S+) (\S+) (\S+) (\S+)", block, re.MULTILINE).groups())
			advance = int(re.search(r"^DWIDTH (\d+)", block, re.MULTILINE)[1])
			rows = block.split("BITMAP\n")[1].split("ENDCHAR")[0].split()
			yield character, advance, [
				(x + column, BASELINE - y - height + row)
				for row, bits in enumerate(rows)
				for column in range(width)
				if int(bits, 16) >> (len(bits) * 4 - 1 - column) & 1
			]


def marks(wanted):
	for character in wanted & MARKS.keys():
		rows = MARKS[character]
		yield character, max(map(len, rows)) + 2, [(x + 1, y + 4) for y, row in enumerate(rows) for x, dot in enumerate(row) if dot == "#"]


def main():
	for language, (source, characters) in CHARACTERS.items():
		wanted = set(LATIN + characters())
		found = list(glyphs(fusion_pixel(f"fusion-pixel-12px-proportional-{source}.bdf"), wanted)) + list(marks(wanted))
		found.sort()
		sheet = Image.new("LA", (COLUMNS * CELL_WIDTH, -(-len(found) // COLUMNS) * CELL_HEIGHT))
		for index, (character, _, pixels) in enumerate(found):
			left, top = index % COLUMNS * CELL_WIDTH, index // COLUMNS * CELL_HEIGHT
			for x, y in pixels:
				if not (0 <= x < CELL_WIDTH and 0 <= y < CELL_HEIGHT):
					raise SystemExit(f"{character} does not fit its cell")
				sheet.putpixel((left + x, top + y), (0, 255))
		sheet.save(FONTS / f"{language}-table-{CELL_WIDTH}-{CELL_HEIGHT}.png", optimize=True)
		lines = [f"{'space' if character == ' ' else character}\t{advance}" for character, advance, _ in found]
		(FONTS / f"{language}.fnt").write_text("tracking=0\n" + "\n".join(lines) + "\n", encoding="utf-8")
		print(f"{language}: {len(found)} characters, not in the source: {len(wanted) - len(found)}")


if __name__ == "__main__":
	main()
