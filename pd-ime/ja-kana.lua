import "pd-ime/kana"

---Japanese on a kana chart. Marks and small kana come after the kana they change: か and ゛ are が.
---@type PdImeMethod
local method = {
	id = "ja-kana",
	language = "ja",
	font = "ja",
	key = "かな",
	name = "日本語 · かな",
	names = { ["en"] = "Japanese (Kana)", ["zh-Hans"] = "日语（假名）", ["zh-Hant"] = "日文（假名）", ["ko"] = "일본어(가나)" },
	hints = { ["en"] = "Type kana, then pick katakana or kanji if you like.", ["zh-Hans"] = "输入假名，也可以选片假名或汉字。", ["zh-Hant"] = "輸入假名，也可以選片假名或漢字。", ["ja"] = "かなを入力。カタカナや漢字も選べる。", ["ko"] = "가나를 입력하고 가타카나나 한자도 고를 수 있어요." },
	sample = "あ",
	marks = "小゛゜",
	rows = { "あいうえお なにぬねの らりるれろ", "かきくけこ はひふへほ わをんー ", "さしすせそ まみむめも ゛゜小  ", "たちつてと や ゆ よ ゐ ゑ  " },
}

---@param from string
---@param to string
---@return table<string, string>
local function change(from, to)
	local changes = {}
	for index = 1, utf8.len(from) do
		changes[utf8.char(utf8.codepoint(from, utf8.offset(from, index)))] = utf8.char(utf8.codepoint(to, utf8.offset(to, index)))
	end
	return changes
end
local CHANGES <const> = {
	["゛"] = change("うかきくけこさしすせそたちつてとはひふへほ", "ゔがぎぐげござじずぜぞだぢづでどばびぶべぼ"),
	["゜"] = change("はひふへほ", "ぱぴぷぺぽ"),
	["小"] = change("あいうえおかけつやゆよわ", "ぁぃぅぇぉゕゖっゃゅょゎ"),
}

function method.read(typed)
	local last = utf8.offset(typed, -1)
	local changes = CHANGES[typed:sub(last)]
	if changes then
		local before = utf8.offset(typed, -2)
		local changed = before and changes[typed:sub(before, last - 1)]
		if not changed then return nil end
		typed = typed:sub(1, before - 1) .. changed
	end
	return typed, "", typed
end

-- か may still become が.
local ENDINGS <const> = {}
for _, mark in ipairs({ "゛", "゜", "小" }) do
	for from, to in pairs(CHANGES[mark]) do
		ENDINGS[from] = ENDINGS[from] or { from }
		table.insert(ENDINGS[from], to)
	end
end
for kana, ends in pairs(ENDINGS) do ENDINGS[kana] = PdIme.endingsOf(ends) end

PdIme.useKana(method, function(typed)
	local last = utf8.offset(typed, -1)
	local ends = ENDINGS[typed:sub(last)]
	if ends then return typed:sub(1, last - 1), ends end
	return (method.read(typed))
end)
PdIme.addMethod(method)
