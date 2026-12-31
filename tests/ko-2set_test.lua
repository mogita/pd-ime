local _, typing = ...
local ko = PdIme.methods["ko-2set"]

-- The keys of a syllable, taken apart by Unicode's rule and then by what the keyboard has
local LEADS <const> = { "ㄱ", "ㄲ", "ㄴ", "ㄷ", "ㄸ", "ㄹ", "ㅁ", "ㅂ", "ㅃ", "ㅅ", "ㅆ", "ㅇ", "ㅈ", "ㅉ", "ㅊ", "ㅋ", "ㅌ", "ㅍ", "ㅎ" }
local VOWELS <const> = { "ㅏ", "ㅐ", "ㅑ", "ㅒ", "ㅓ", "ㅔ", "ㅕ", "ㅖ", "ㅗ", "ㅗㅏ", "ㅗㅐ", "ㅗㅣ", "ㅛ", "ㅜ", "ㅜㅓ", "ㅜㅔ", "ㅜㅣ", "ㅠ", "ㅡ", "ㅡㅣ", "ㅣ" }
local TAILS <const> = { "", "ㄱ", "ㄲ", "ㄱㅅ", "ㄴ", "ㄴㅈ", "ㄴㅎ", "ㄷ", "ㄹ", "ㄹㄱ", "ㄹㅁ", "ㄹㅂ", "ㄹㅅ", "ㄹㅌ", "ㄹㅍ", "ㄹㅎ", "ㅁ", "ㅂ", "ㅂㅅ", "ㅅ", "ㅆ", "ㅇ", "ㅈ", "ㅊ", "ㅋ", "ㅌ", "ㅍ", "ㅎ" }
local function keysOf(text)
	local keys = ""
	for _, codepoint in utf8.codes(text) do
		local index = codepoint - 0xAC00
		if index < 0 then
			keys = keys .. utf8.char(codepoint)
		else
			keys = keys .. LEADS[index // 588 + 1] .. VOWELS[index % 588 // 28 + 1] .. TAILS[index % 28 + 1]
		end
	end
	return keys
end

---Types without the keyboard, one key at a time, as the keyboard hands them on
local function join(keys)
	local text, typed, shown = "", "", ""
	for _, codepoint in utf8.codes(keys) do
		local done, rest
		shown, done, rest = ko.read(typed .. utf8.char(codepoint))
		text, typed = text .. done, rest
		assert(select(1, ko.read(typed)) == shown, "the keys left over look the same: " .. keys)
	end
	return text .. shown
end

-- Every syllable, on its own and before a syllable that starts with a vowel key or a consonant key
for codepoint = 0xAC00, 0xD7A3 do
	local syllable = utf8.char(codepoint)
	assert(join(keysOf(syllable)) == syllable, "cannot type " .. syllable)
	assert(join(keysOf(syllable .. "이")) == syllable .. "이", "cannot type 이 after " .. syllable)
	local font = playdate.graphics.font.new("pd-ime/fonts/ko")
	assert(font:getTextWidth(syllable) > 0, "the font cannot show " .. syllable)
end
for _, text in ipairs({ "안녕하세요", "닭이", "달기", "깎아", "가까이", "없어", "괜찮아", "값을", "뷁", "의사", "ㅋㅋ", "ㅠㅠ", "ㅏㄱ" }) do
	assert(join(keysOf(text)) == text, "cannot type " .. text)
end

local result
local keyboard = PdIme.new({ method = "ko-2set", maxLength = 7, onDone = function(text) result = text end })
local presses = typing.type(keyboard, keysOf("홍길동"))
assert(keyboard.text .. keyboard.shown == "홍길동" and presses <= 40, "홍길동 takes " .. presses .. " presses")

-- B takes a syllable in progress apart, and finished ones back whole.
typing.press(keyboard, "b")
assert(keyboard.text .. keyboard.shown == "홍길도", "B takes back the last letter")
typing.press(keyboard, "b")
typing.press(keyboard, "b")
assert(keyboard.text .. keyboard.shown == "홍길", "then the rest of the syllable")
typing.press(keyboard, "b")
assert(keyboard.text .. keyboard.shown == "홍", "then a finished syllable")

-- What is being typed is text already, so every way out keeps it.
typing.type(keyboard, keysOf("금"))
typing.choose(keyboard, "공백")
typing.type(keyboard, keysOf("보"))
typing.choose(keyboard, "123")
typing.choose(keyboard, "7")
typing.choose(keyboard, "한글")
typing.type(keyboard, keysOf("검"))
typing.choose(keyboard, "확인")
assert(result == "홍금 보7검", "accepting keeps the syllable in progress: " .. tostring(result))

-- A letter may not split a full text into one syllable too many.
keyboard = PdIme.new({ method = "ko-2set", maxLength = 1, onDone = function(text) result = text end })
typing.type(keyboard, keysOf("한"))
local reached = {}
for place in pairs(typing.places(keyboard)) do
	if type(place) == "table" then reached[place.label] = true end
end
assert(reached["ㅈ"] and reached["ㅎ"], "ㄴ still grows to ㄵ and ㄶ")
assert(not reached["ㅏ"] and not reached["ㄱ"], "but no second syllable starts")
typing.choose(keyboard, "확인")
assert(result == "한")
