import "pd-ime/keyboard"

---Traditional Chinese in full pinyin, for players who never learned zhuyin. v stands for ü.
---@type PdImeMethod
local method = {
	id = "zh-hant-pinyin",
	language = "zh-Hant",
	font = "zh-hant",
	key = "拼音",
	name = "繁體中文 · 拼音",
	names = { ["en"] = "Chinese (Traditional, Pinyin)", ["zh-Hans"] = "繁体中文（拼音）", ["ja"] = "中国語（繁体字・ピンイン）", ["ko"] = "중국어(번체, 병음)" },
	hints = { ["en"] = "Type pinyin, then pick a character.", ["zh-Hans"] = "输入拼音，再选字。", ["zh-Hant"] = "輸入拼音，再選字。", ["ja"] = "ピンインを入力して、字を選ぶ。", ["ko"] = "병음을 입력하고 글자를 고르세요." },
	sample = "嗎",
	rows = { "qwertyuiop", "asdfghjkl", "zxcvbnm" },
}
PdIme.useTable(method, import "pd-ime/data/pinyin-hant")
PdIme.addMethod(method)
