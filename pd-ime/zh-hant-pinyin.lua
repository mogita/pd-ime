import "pd-ime/keyboard"

---Traditional Chinese in full pinyin, for players who never learned zhuyin. v stands for ü.
---@type PdImeLanguage
PdIme.zhHantPinyin = {
	id = "zh-hant",
	sample = "中",
	rows = { "qwertyuiop", "asdfghjkl", "zxcvbnm" },
	labels = { page = "拼音", space = "空白", cancel = "取消", accept = "確定", delete = "刪除", hint = "輸入拼音，再選字。" },
}
PdIme.useTable(PdIme.zhHantPinyin, import "pd-ime/data/pinyin-hant")
