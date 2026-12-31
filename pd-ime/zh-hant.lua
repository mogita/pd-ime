import "pd-ime/keyboard"

---Traditional Chinese in zhuyin, on the keyboard that Taiwan uses: type the letters of a syllable, add its tone for a shorter list, then pick the character.
---@type PdImeLanguage
PdIme.zhHant = {
	id = "zh-hant",
	sample = "中",
	rows = { "ㄅㄉˇˋㄓˊ˙ㄚㄞㄢㄦ", "ㄆㄊㄍㄐㄔㄗㄧㄛㄟㄣ", "ㄇㄋㄎㄑㄕㄘㄨㄜㄠㄤ", "ㄈㄌㄏㄒㄖㄙㄩㄝㄡㄥ" },
	labels = { page = "注音", space = "空白", cancel = "取消", accept = "確定", delete = "刪除", hint = "輸入注音，再選字。" },
}
PdIme.useTable(PdIme.zhHant, import "pd-ime/data/zhuyin")
