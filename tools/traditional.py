#!/usr/bin/env python3
"""Make pd-ime/data/zhuyin.lua and pd-ime/data/pinyin-hant.lua: every syllable with its traditional characters, common ones first.

Characters: Big5, and the few others that McBopomofo counts as standard.
Readings and order: github.com/openvanilla/McBopomofo (MIT).
"""
import unicodedata
from collections import defaultdict

from sources import ROOT, text, write_table

# The first tone has no mark.
TONES = "ˊˇˋ˙"


def tables():
	"""Both take a syllable without its tone. Zhuyin also takes the tone, which leaves fewer characters to pick from."""
	counts = {}
	for line in text("phrase.occ").splitlines():
		fields = line.split()
		if len(fields) == 2:
			counts[fields[0]] = int(fields[1])
	# How often a character with several readings has each of them: always, half as often, a quarter, never.
	shares = defaultdict(dict)
	for share, name in ((1, "heterophony1.list"), (1 / 2, "heterophony2.list"), (1 / 4, "heterophony3.list")):
		for line in text(name).splitlines():
			character, reading = line.split()
			shares[character][reading] = share

	zhuyin, pinyin = defaultdict(dict), defaultdict(dict)
	for line in text("BPMFBase.txt").splitlines():
		character, reading, letters, _, standard = line.split()
		# Big5 has 兀 and 嗀 twice; only the usual one stays.
		if ord(character) < 0x3400 or unicodedata.normalize("NFC", character) != character or (standard == "utf8" and not character.encode("big5", errors="ignore")):
			continue
		weight = counts.get(character, 0) * (shares[character].get(reading, 0) if character in shares else 1)
		for table, typed in ((zhuyin, reading), (zhuyin, reading.rstrip(TONES)), (pinyin, letters.rstrip("12345"))):
			table[typed][character] = max(table[typed].get(character, 0), weight)
	# As on the keyboard for simplified characters, v stands for ü, and lue and nue work with both.
	for syllable in ("lue", "nue"):
		pinyin[syllable.replace("u", "v")] = pinyin[syllable]
	# Characters that were never counted follow in the order of Big5, which starts with its common half.
	big5 = lambda character: character.encode("big5hkscs", errors="ignore") or b"\xff"
	return [
		{syllable: "".join(sorted(table[syllable], key=lambda character: (-table[syllable][character], big5(character)))) for syllable in table}
		for table in (zhuyin, pinyin)
	]


if __name__ == "__main__":
	for name, table in zip(("zhuyin", "pinyin-hant"), tables()):
		write_table(ROOT / f"pd-ime/data/{name}.lua", table, "Made by tools/traditional.py; do not edit. License: licenses/zhuyin.txt")
