#!/usr/bin/env python3
"""Make pd-ime/data/pinyin.lua: every syllable with its simplified characters, common ones first.

Characters: the 8,105 of China's standard list and the 6,763 of GB 2312.
Readings: github.com/mozillazg/pinyin-data (MIT). Order: github.com/rime/rime-pinyin-simp (Apache-2.0).
"""
import re
import unicodedata
from collections import defaultdict

from sources import ROOT, text, write_table

TONES = "\u0300\u0301\u0304\u030c"
# Interjections also have readings nobody types, such as hng, ng, and ê.
USUAL = re.compile("[a-z]*[aeiouv][a-z]*")
# One interjection, and the parts of characters that GB 2312 lists on their own
MISSING = dict(zip("呣擗匚冫冖阝凵廾辶屮肀钅疒衤虍", "mou pi fang bing mi fu qian gong chuo che yu jin ne yi hu".split()))


def gb2312():
	for high in range(0xB0, 0xF8):
		for low in range(0xA1, 0xFF):
			yield from bytes((high, low)).decode("gb2312", errors="ignore")


def typed(reading):
	"""lǜ -> lv, as Chinese keyboards write it."""
	letters = "".join(mark for mark in unicodedata.normalize("NFD", reading) if mark not in TONES)
	return letters.replace("u\u0308", "v")


def table():
	readings = {}
	for line in text("kTGHZ2013.txt").splitlines():
		match = re.match(r"U\+([0-9A-F]+): (\S+)", line)
		if match:
			readings[chr(int(match[1], 16))] = {typed(reading) for reading in match[2].split(",")}
	weights = defaultdict(dict)
	for line in text("pinyin_simp.dict.yaml").splitlines():
		fields = line.split("\t")
		if len(fields) == 3 and len(fields[0]) == 1:
			weights[fields[0]][fields[1]] = float(fields[2])

	syllables = defaultdict(set)
	for character in readings.keys() | set(gb2312()):
		usual = set(filter(USUAL.fullmatch, readings.get(character, ()))) or set(filter(USUAL.fullmatch, weights[character])) or {MISSING[character]}
		for syllable in usual:
			syllables[syllable].add(character)
	# Most keyboards also take lue and nue.
	for syllable in ("lve", "nve"):
		syllables[syllable.replace("v", "u")] = syllables[syllable]
	order = {"lve": "lue", "nve": "nue"}
	return {
		syllable: "".join(sorted(syllables[syllable], key=lambda character: (-weights[character].get(order.get(syllable, syllable), -1), character)))
		for syllable in sorted(syllables)
	}


if __name__ == "__main__":
	write_table(ROOT / "pd-ime/data/pinyin.lua", table(), "Made by tools/pinyin.py; do not edit. Licenses: licenses/pinyin.txt")
