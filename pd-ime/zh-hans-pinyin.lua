import "pd-ime/keyboard"

---Simplified Chinese in full pinyin: type the letters of a syllable, then pick the character. v stands for ü.
---@type PdImeMethod
local method = {
	id = "zh-hans-pinyin",
	language = "zh-Hans",
	font = "zh-hans",
	key = "拼音",
	name = "简体中文 · 拼音",
	names = { ["en"] = "Chinese (Simplified, Pinyin)", ["zh-Hant"] = "簡體中文（拼音）", ["ja"] = "中国語（簡体字・ピンイン）", ["ko"] = "중국어(간체, 병음)" },
	hints = { ["en"] = "Type pinyin, then pick a character.", ["zh-Hans"] = "输入拼音，再选字。", ["zh-Hant"] = "輸入拼音，再選字。", ["ja"] = "ピンインを入力して、字を選ぶ。", ["ko"] = "병음을 입력하고 글자를 고르세요." },
	sample = "们",
	rows = { "qwertyuiop", "asdfghjkl", "zxcvbnm" },
}
PdIme.useTable(method, import "pd-ime/data/pinyin")
PdIme.addMethod(method)
