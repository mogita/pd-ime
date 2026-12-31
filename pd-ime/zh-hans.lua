import "pd-ime/keyboard"

---Simplified Chinese in full pinyin: type the letters of a syllable, then pick the character. v stands for ü.
---@type PdImeLanguage
PdIme.zhHans = {
	id = "zh-hans",
	sample = "中",
	rows = { "qwertyuiop", "asdfghjkl", "zxcvbnm" },
	labels = { page = "拼音", space = "空格", cancel = "取消", accept = "确定", delete = "删除", hint = "输入拼音，再选字。" },
}
PdIme.useTable(PdIme.zhHans, import "pd-ime/data/pinyin")
