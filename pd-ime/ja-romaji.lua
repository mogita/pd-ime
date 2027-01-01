import "pd-ime/kana"

local romaji = import "pd-ime/data/romaji"

---Japanese in Latin letters, as on a computer: ka becomes か as soon as it is complete.
---@type PdImeMethod
local method = {
	id = "ja-romaji",
	language = "ja",
	font = "ja",
	key = "ローマ",
	name = "日本語 · ローマ字",
	names = { ["en"] = "Japanese (Romaji)", ["zh-Hans"] = "日语（罗马字）", ["zh-Hant"] = "日文（羅馬字）", ["ko"] = "일본어(로마자)" },
	hints = { ["en"] = "Type romaji, then pick katakana or kanji if you like.", ["zh-Hans"] = "输入罗马字，也可以选片假名或汉字。", ["zh-Hant"] = "輸入羅馬字，也可以選片假名或漢字。", ["ja"] = "ローマ字で入力。カタカナや漢字も選べる。", ["ko"] = "로마자로 입력하고 가타카나나 한자도 고를 수 있어요." },
	sample = "あ",
	rows = { "qwertyuiop", "asdfghjklー", "zxcvbnm" },
}

---@param typed string
---@return string kana
---@return string letters The last syllable, which may still be incomplete
local function split(typed)
	-- Not %l, because Playdate also counts bytes of kana as lowercase letters.
	local kana, letters = typed:match("^([^a-z]*)(.*)$")
	if letters:find("^n") and not (romaji.kana[letters] or romaji.starts[letters]) then return kana .. "ん", letters:sub(2) end
	if letters == "tc" or (#letters == 2 and letters:sub(1, 1) == letters:sub(2) and not romaji.kana[letters]) then return kana .. "っ", letters:sub(2) end
	return kana, letters
end

function method.read(typed)
	local kana, letters = split(typed)
	-- n is ん until a letter follows that makes it な or にゃ.
	if letters == "n" then return kana .. "ん", "", typed end
	if romaji.kana[letters] or not letters:find("[a-z]") then
		kana = kana .. (romaji.kana[letters] or letters)
		return kana, "", kana
	end
	local ends = romaji.starts[letters]
	if not ends then return nil end
	return kana .. letters, "", kana .. letters, kana .. ends:match("^[^ ]+")
end

-- Everything that the start of a syllable can become. k may also become kk, which is っ and another k.
local ENDINGS <const> = {}
for letters, ends in pairs(romaji.starts) do
	local all = {}
	for _, before in ipairs(#letters == 1 and letters ~= "n" and { "", "っ" } or { "" }) do
		for ending in ends:gmatch("[^ ]+") do table.insert(all, before .. ending) end
	end
	ENDINGS[letters] = PdIme.endingsOf(all)
end

PdIme.useKana(method, function(typed)
	local kana, letters = split(typed)
	if ENDINGS[letters] then return kana, ENDINGS[letters] end
	return (method.read(typed))
end)
PdIme.addMethod(method)
