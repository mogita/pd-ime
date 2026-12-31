"""What the scripts share: downloads of fixed versions into build/sources, and the format of the tables."""
import hashlib
import io
import urllib.request
import zipfile
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FOLDER = ROOT / "build/sources"
FUSION = "https://github.com/TakWolf/fusion-pixel-font/releases/download/2026.11.10/fusion-pixel-font-12px-proportional-bdf-v2026.11.10.zip"
SOURCES = {
	"kTGHZ2013.txt": ("https://raw.githubusercontent.com/mozillazg/pinyin-data/5294a278fbb187bd8fe966b7e83151e0416f22b3/kTGHZ2013.txt", "83be5ecdfe0b8fcc1202ae45882a2f983c013db87ba68369d94a4dad775382bb"),
	"pinyin_simp.dict.yaml": ("https://raw.githubusercontent.com/rime/rime-pinyin-simp/615f87326eb3a03bc529c1e0c63b2f6bd30fa456/pinyin_simp.dict.yaml", "e341598343a0f0f2035bb1aafc34a7f3bb7887deeecb3f60796262aaa2983e6b"),
	"fusion-pixel.zip": (FUSION, "a578bd89ef70f7b17dd8208046de12e70925a4fbda7142242c03de6d8334a275"),
}


def fetch(name):
	path = FOLDER / name
	url, digest = SOURCES[name]
	if not path.exists():
		FOLDER.mkdir(parents=True, exist_ok=True)
		with urllib.request.urlopen(url, timeout=60) as answer:
			path.write_bytes(answer.read())
	data = path.read_bytes()
	if hashlib.sha256(data).hexdigest() != digest:
		raise SystemExit(f"{path} is not the expected version; delete it and try again")
	return data


def text(name):
	return fetch(name).decode("utf-8")


def write_table(path, syllables, note):
	"""Writes what PdIme.useTable reads: syllable -> characters, and start of a syllable -> keys that can follow."""
	following = defaultdict(set)
	for syllable in syllables:
		for length in range(len(syllable)):
			following[syllable[:length]].add(syllable[length])
	entries = lambda table: [f'\t\t["{key}"] = "{"".join(table[key])}",' for key in sorted(table)]
	lines = [f"-- {note}", "return {", "\tcharacters = {", *entries(syllables), "\t},"]
	lines += ["\tnext = {", *entries({start: sorted(keys) for start, keys in following.items()}), "\t},", "}", ""]
	path.write_text("\n".join(lines), encoding="utf-8")
	print(f"{len(syllables)} syllables, {len(set(''.join(syllables.values())))} characters, {path.stat().st_size} bytes")


def fusion_pixel(name):
	with zipfile.ZipFile(io.BytesIO(fetch("fusion-pixel.zip"))) as archive:
		return archive.read(name).decode("utf-8")
