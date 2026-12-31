local fake, typing = ...
typing.proveTable(PdIme.zhHant, "pd-ime/data/zhuyin.lua")
typing.proveTable(PdIme.zhHantPinyin, "pd-ime/data/pinyin-hant.lua")

-- Every zhuyin letter and tone has a key, and the row of eleven stays inside the frame.
local keyboard = PdIme.new({ language = PdIme.zhHant, onDone = function() end })
local keys = {}
for _, key in ipairs(keyboard.keys) do
	keys[key.text or ""] = true
	assert(key.x >= 20 and key.x + key.width <= 380, key.label .. " is off the keyboard")
end
for codepoint = 0x3105, 0x3129 do assert(keys[utf8.char(codepoint)], "no key for " .. utf8.char(codepoint)) end
for _, tone in ipairs({ "ˊ", "ˇ", "ˋ", "˙" }) do assert(keys[tone], "no key for " .. tone) end

-- A tone is a choice: with it, fewer characters are left.
typing.type(keyboard, "ㄐㄧㄢ")
local all = #keyboard.candidates
typing.type(keyboard, "ˋ")
assert(#keyboard.candidates > 5 and #keyboard.candidates < all / 2, all .. " characters, " .. #keyboard.candidates .. " with a tone")
typing.choose(keyboard, "劍")
local presses = typing.type(keyboard, "ㄌㄨㄥ", "龍")
assert(keyboard.text == "劍龍" and presses <= 25, "龍 takes " .. presses .. " presses")

keyboard = PdIme.new({ language = PdIme.zhHantPinyin, onDone = function() end })
presses = typing.type(keyboard, "jian", "劍")
assert(presses <= 25, "劍 takes " .. presses .. " presses")
typing.type(keyboard, "lv", "綠")
assert(keyboard.text == "劍綠", "v stands for ü")

-- Both share one font, which is loaded once.
local loaded, new = 0, playdate.graphics.font.new
playdate.graphics.font.new = function(path)
	loaded = loaded + 1
	return new(path)
end
for _, language in ipairs({ PdIme.zhHant, PdIme.zhHantPinyin }) do assert(PdIme.new({ language = language, onDone = function() end }).font == fake.fonts["pd-ime/fonts/zh-hant"]) end
assert(loaded == 0, "the font was loaded before")
playdate.graphics.font.new = new
