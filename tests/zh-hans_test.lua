local fake, typing = ...
local words = dofile("pd-ime/data/pinyin.lua").characters
local font = fake.fonts["pd-ime/fonts/zh-hans"]

local typable, prefixes = {}, { [""] = true }
for syllable, characters in pairs(words) do
	assert(syllable:match("^%l+$") and #syllable <= 6, "syllable is typed with plain letters: " .. syllable)
	for length = 1, #syllable do prefixes[syllable:sub(1, length)] = true end
	for _, codepoint in utf8.codes(characters) do typable[utf8.char(codepoint)] = true end
end
for character in pairs(font.widths) do
	if utf8.codepoint(character) >= 0x3400 and utf8.codepoint(character) < 0xFE00 then
		assert(typable[character], "the font has a character that cannot be typed: " .. character)
	end
end

-- After any start of a syllable, the D-pad alone reaches every letter that can follow and every character on offer. Together they are every character of the font.
local keyboard = PdIme.new({ language = PdIme.zhHans, onDone = function() end })
local offered = {}
for prefix in pairs(prefixes) do
	keyboard.typed = prefix
	keyboard:_refresh()
	while keyboard.checked < #keyboard.offered do keyboard:update(0) end
	local reached = typing.places(keyboard)
	for key in pairs(reached) do
		if type(key) == "table" and key.text then assert(prefixes[prefix .. key.text], prefix .. " cannot go on to " .. key.text) end
	end
	for next in pairs(prefixes) do
		if #next == #prefix + 1 and next:sub(1, #prefix) == prefix then
			local found = false
			for key in pairs(reached) do found = found or type(key) == "table" and key.text == next:sub(-1) end
			assert(found, prefix .. " does not lead to " .. next)
		end
	end
	for index, character in ipairs(keyboard.candidates) do
		assert(reached[index], prefix .. " cannot reach " .. character)
		assert(font.widths[character], "the font cannot show " .. character)
		offered[character] = true
	end
end
for character in pairs(typable) do assert(offered[character] or not font.widths[character], character .. " is never offered") end

keyboard = PdIme.new({ language = PdIme.zhHans, onDone = function() end })
local presses = typing.type(keyboard, "jian", "剑")
assert(keyboard.text == "剑" and keyboard.typed == "" and presses <= 20, "剑 takes " .. presses .. " presses")
typing.type(keyboard, "lv", "绿")
assert(keyboard.text == "剑绿", "v stands for ü")
