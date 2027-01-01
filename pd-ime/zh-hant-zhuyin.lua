import "pd-ime/keyboard"

---Traditional Chinese in zhuyin, on the keyboard that Taiwan uses: type the letters of a syllable, add its tone for a shorter list, then pick the character.
---@type PdImeMethod
local method = {
	id = "zh-hant-zhuyin",
	language = "zh-Hant",
	font = "zh-hant",
	key = "注音",
	name = "繁體中文 · 注音",
	names = { ["en"] = "Chinese (Traditional, Zhuyin)", ["zh-Hans"] = "繁体中文（注音）", ["ja"] = "中国語（繁体字・注音）", ["ko"] = "중국어(번체, 주음)" },
	hints = { ["en"] = "Type zhuyin, then pick a character.", ["zh-Hans"] = "输入注音，再选字。", ["zh-Hant"] = "輸入注音，再選字。", ["ja"] = "注音を入力して、字を選ぶ。", ["ko"] = "주음을 입력하고 글자를 고르세요." },
	sample = "嗎",
	rows = { "ㄅㄉˇˋㄓˊ˙ㄚㄞㄢㄦ", "ㄆㄊㄍㄐㄔㄗㄧㄛㄟㄣ", "ㄇㄋㄎㄑㄕㄘㄨㄜㄠㄤ", "ㄈㄌㄏㄒㄖㄙㄩㄝㄡㄥ" },
}
PdIme.useTable(method, import "pd-ime/data/zhuyin")
PdIme.addMethod(method)
