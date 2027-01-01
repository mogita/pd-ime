#!/usr/bin/env python3
"""Make pd-ime/data/kanji.lua and pd-ime/data/romaji.lua: every reading with its kanji, common ones first, and the kana that letters stand for.

Both from github.com/google/mozc: its list of single kanji and its keyboard table (BSD), and how common a kanji is for a reading, from its dictionary (NAIST and ICOT terms).
"""
import re
import unicodedata
from collections import defaultdict

from sources import ROOT, text, write_lua, write_table

KANA = re.compile("[ぁ-ゖー]+")
# xka and xke are always katakana. The table also has arrows, such as zh, which names do not need and the font lacks.
TYPED = re.compile("[ぁ-ゖァ-ヶー]+")
# Signs that names need, with what computers take for them: 佐々木, ジャン・ポール
SIGNS = {"々": ("おなじ", "どう", "のま", "くりかえし"), "・": ("てん", "なかぐろ", "なかてん")}
LETTERS = re.compile("[a-z]+")


def is_kanji(character):
	# Unicode has some kanji a second time for old encodings; only the usual one stays.
	return character in "々〆" or (ord(character) >= 0x3400 and unicodedata.normalize("NFC", character) == character)


def kanji():
	costs = defaultdict(dict)
	for number in range(10):
		for line in text(f"dictionary0{number}.txt").splitlines():
			reading, _, _, cost, word = line.split("\t")[:5]
			if len(word) == 1 and is_kanji(word):
				costs[reading][word] = min(int(cost), costs[reading].get(word, 1 << 30))
	for sign, readings in SIGNS.items():
		for reading in readings:
			costs[reading][sign] = 1 << 29
	listed = {}
	for line in text("single_kanji.tsv").splitlines():
		reading, characters = line.split("\t")[:2]
		listed[reading] = "".join(filter(is_kanji, characters))
	table = {}
	for reading in filter(KANA.fullmatch, sorted(costs.keys() | listed.keys())):
		# What the dictionary does not count follows in the order of the list.
		characters = sorted(costs[reading], key=costs[reading].get)
		table[reading] = "".join(characters) + "".join(character for character in listed.get(reading, "") if character not in costs[reading])
	return {reading: characters for reading, characters in table.items() if characters}


def romaji():
	kana = {}
	for line in text("romanji-hiragana.tsv").splitlines():
		letters, *rest = line.split("\t")
		# A third field is what stays of a double consonant such as kk, which needs no table.
		if LETTERS.fullmatch(letters) and len(rest) == 1 and TYPED.fullmatch(rest[0]):
			kana[letters] = rest[0]
	# Everything that the start of a syllable can still become, shortest first
	starts = defaultdict(set)
	for letters in kana:
		for length in range(1, len(letters)):
			starts[letters[:length]].add(kana[letters])
	return kana, {start: " ".join(sorted(ends, key=lambda end: (len(end), end))) for start, ends in starts.items()}


if __name__ == "__main__":
	note = "Made by tools/japanese.py; do not edit. License: licenses/kanji.txt"
	write_table(ROOT / "pd-ime/data/kanji.lua", kanji(), note)
	kana, starts = romaji()
	write_lua(ROOT / "pd-ime/data/romaji.lua", note, kana=kana, starts=starts)
