import "pd-ime/keyboard"

---Korean on the standard keyboard with two sets of letters. The letters join into syllables by a fixed rule, so there is nothing to pick.
---@type PdImeLanguage
PdIme.ko = {
	id = "ko",
	sample = "한",
	-- Double letters, which need Shift on a computer, sit above their single ones.
	rows = { "ㅃㅉㄸㄲㅆ   ㅒㅖ", "ㅂㅈㄷㄱㅅㅛㅕㅑㅐㅔ", "ㅁㄴㅇㄹㅎㅗㅓㅏㅣ", "ㅋㅌㅊㅍㅠㅜㅡ" },
	labels = { page = "한글", space = "공백", cancel = "취소", accept = "확인", delete = "지우기" },
	direct = true,
}

---@param letters string
---@return table<string, number>
local function places(letters)
	local found, index = {}, 0
	for _, codepoint in utf8.codes(letters) do
		found[utf8.char(codepoint)] = index
		index = index + 1
	end
	return found
end

-- In the order Unicode builds its 11,172 syllables from
local LEADS <const> = places("ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ")
local VOWELS <const> = places("ㅏㅐㅑㅒㅓㅔㅕㅖㅗㅘㅙㅚㅛㅜㅝㅞㅟㅠㅡㅢㅣ")
-- 0 is a syllable that ends in its vowel.
local TAILS <const> = places("-ㄱㄲㄳㄴㄵㄶㄷㄹㄺㄻㄼㄽㄾㄿㅀㅁㅂㅄㅅㅆㅇㅈㅊㅋㅌㅍㅎ")
local JOINED <const> = {
	["ㅗㅏ"] = "ㅘ", ["ㅗㅐ"] = "ㅙ", ["ㅗㅣ"] = "ㅚ", ["ㅜㅓ"] = "ㅝ", ["ㅜㅔ"] = "ㅞ", ["ㅜㅣ"] = "ㅟ", ["ㅡㅣ"] = "ㅢ",
	["ㄱㅅ"] = "ㄳ", ["ㄴㅈ"] = "ㄵ", ["ㄴㅎ"] = "ㄶ", ["ㄹㄱ"] = "ㄺ", ["ㄹㅁ"] = "ㄻ", ["ㄹㅂ"] = "ㄼ", ["ㄹㅅ"] = "ㄽ",
	["ㄹㅌ"] = "ㄾ", ["ㄹㅍ"] = "ㄿ", ["ㄹㅎ"] = "ㅀ", ["ㅂㅅ"] = "ㅄ",
}

---@param lead string?
---@param vowel string?
---@param tail string?
---@return string
local function syllable(lead, vowel, tail)
	if not (lead and vowel) then return lead or vowel or "" end
	return utf8.char(0xAC00 + (LEADS[lead] * 21 + VOWELS[vowel]) * 28 + TAILS[tail or "-"])
end

---@param typed string
function PdIme.ko.read(typed)
	local done, rest, lead, vowel, tail = "", "", nil, nil, nil
	-- The end of the syllable without the letter typed last
	local shorterTail, lastLetter
	for _, codepoint in utf8.codes(typed) do
		local letter = utf8.char(codepoint)
		if VOWELS[letter] then
			if tail then
				-- The last letter turns out to start the next syllable: 한 + ㅏ is 하나.
				done, lead, vowel, tail = done .. syllable(lead, vowel, shorterTail), lastLetter, letter, nil
				rest = lead .. letter
			elseif vowel and JOINED[vowel .. letter] then
				vowel, rest = JOINED[vowel .. letter], rest .. letter
			elseif vowel then
				done, lead, vowel, rest = done .. syllable(lead, vowel), nil, letter, letter
			else
				vowel, rest = letter, rest .. letter
			end
		elseif lead and vowel and not tail and TAILS[letter] then
			tail, shorterTail, lastLetter, rest = letter, nil, letter, rest .. letter
		elseif tail and JOINED[tail .. letter] then
			tail, shorterTail, lastLetter, rest = JOINED[tail .. letter], tail, letter, rest .. letter
		else
			done, lead, vowel, tail, rest = done .. syllable(lead, vowel, tail), letter, nil, nil, letter
		end
	end
	return syllable(lead, vowel, tail), done, rest
end
