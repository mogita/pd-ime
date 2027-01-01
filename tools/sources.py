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
MCBOPOMOFO = "https://raw.githubusercontent.com/openvanilla/McBopomofo/71863c0f938337c6f5752d0f1fa9d7aacc5932b9/Source/Data/"
MOZC = "https://raw.githubusercontent.com/google/mozc/83e3c2bc7dd937cdfaeefc12dffce68a1e4a58bb/src/data/"
SOURCES = {
	"kTGHZ2013.txt": ("https://raw.githubusercontent.com/mozillazg/pinyin-data/5294a278fbb187bd8fe966b7e83151e0416f22b3/kTGHZ2013.txt", "83be5ecdfe0b8fcc1202ae45882a2f983c013db87ba68369d94a4dad775382bb"),
	"pinyin_simp.dict.yaml": ("https://raw.githubusercontent.com/rime/rime-pinyin-simp/615f87326eb3a03bc529c1e0c63b2f6bd30fa456/pinyin_simp.dict.yaml", "e341598343a0f0f2035bb1aafc34a7f3bb7887deeecb3f60796262aaa2983e6b"),
	"BPMFBase.txt": (MCBOPOMOFO + "BPMFBase.txt", "0acea11158afb2d4bf6e81729b427c3807c377c9656f6438221ac510ccae29bd"),
	"phrase.occ": (MCBOPOMOFO + "phrase.occ", "e49792f31895eff20b8f7360024d7f284494bac40fbb0fdea19ac5e0b79d99b2"),
	"heterophony1.list": (MCBOPOMOFO + "heterophony1.list", "b985ebc3327002eb83aa29c1405c43d578ca35c10c4a05bc2cf588a33609fbad"),
	"heterophony2.list": (MCBOPOMOFO + "heterophony2.list", "b5635cff5c108a80c8bd6728333a3f8c389e3b931791faabe99d3d7ead4694e3"),
	"heterophony3.list": (MCBOPOMOFO + "heterophony3.list", "8be3f37fe419744c3792df1bdfc67a0abdb215dbbb759c92204d4f8d68a32cd9"),
	"single_kanji.tsv": (MOZC + "single_kanji/single_kanji.tsv", "bfa6a4be1319a144f770ba281dfc04091a05320e334357f949b293dc5f9c3d0c"),
	"romanji-hiragana.tsv": (MOZC + "preedit/romanji-hiragana.tsv", "fcb900e311d32ced05499c86e236d1084fb0c0937398deb6311fc6c7287a7821"),
	"dictionary00.txt": (MOZC + "dictionary_oss/dictionary00.txt", "5b81c3daccdb4cd61606d61f136ed1f553df64ffde3f3ebcb586e389fb298f83"),
	"dictionary01.txt": (MOZC + "dictionary_oss/dictionary01.txt", "1cc98c17fb138adacfa380074519923b3509fa6b153eb2bb71ca0889e090c80a"),
	"dictionary02.txt": (MOZC + "dictionary_oss/dictionary02.txt", "5541d559213a80dfd63c81b1e6976f20d5321342103cdb1e3b8aeb727fb4f99f"),
	"dictionary03.txt": (MOZC + "dictionary_oss/dictionary03.txt", "2f40116c3fc09edea0989f2856f556a34d25f1cc239b56e7243e175c30290a8f"),
	"dictionary04.txt": (MOZC + "dictionary_oss/dictionary04.txt", "1b08889c527afc3dad403f89452d1fc60187fed8131eb1101ffadb0ecb82bc9a"),
	"dictionary05.txt": (MOZC + "dictionary_oss/dictionary05.txt", "614b4b8246173e68d80bfaae897dfb4990eac3ee9c8bb2eedc3c1f2a3d681d00"),
	"dictionary06.txt": (MOZC + "dictionary_oss/dictionary06.txt", "f22dd6184e46e49ec302b42746626af3d4e0ecd269b3b96316e57343af777c34"),
	"dictionary07.txt": (MOZC + "dictionary_oss/dictionary07.txt", "d05ecfb3d4e4ae721637dba56ff63057255ebb8e350b0e2996796df9323a5755"),
	"dictionary08.txt": (MOZC + "dictionary_oss/dictionary08.txt", "b5446c22b68efed2f8b070abd8b127d352a74c21398e59ab40dbf5b4f8ae8906"),
	"dictionary09.txt": (MOZC + "dictionary_oss/dictionary09.txt", "1258bf824c44186917a6501884f336b7c04aad1983e7d7e60573800ef39aa886"),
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


def write_lua(path, note, table=None, **tables):
	"""Writes one table of texts, or several with names, one entry per line."""
	entries = lambda table, indent: [f'{indent}["{key}"] = "{table[key]}",' for key in sorted(table)]
	lines = entries(table, "\t") if table else []
	for name in tables:
		lines += [f"\t{name} = {{", *entries(tables[name], "\t\t"), "\t},"]
	path.write_text("\n".join([f"-- {note}", "return {", *lines, "}", ""]), encoding="utf-8")
	print(f"{path.name}: {path.stat().st_size} bytes")


def write_table(path, syllables, note):
	"""Writes what PdIme.useTable reads: syllable -> characters, and start of a syllable -> keys that can follow."""
	following = defaultdict(set)
	for syllable in syllables:
		for length in range(len(syllable)):
			following[syllable[:length]].add(syllable[length])
	write_lua(path, note, characters=syllables, next={start: "".join(sorted(keys)) for start, keys in following.items()})
	print(f"{len(syllables)} syllables, {len(set(''.join(syllables.values())))} characters, {path.stat().st_size} bytes")


def fusion_pixel(name):
	with zipfile.ZipFile(io.BytesIO(fetch("fusion-pixel.zip"))) as archive:
		return archive.read(name).decode("utf-8")
