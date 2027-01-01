-- The cursor in the text: up from the top row of keys goes there, and then players insert and delete at any place.
local fake, typing = ...
local press, choose = typing.press, typing.choose

local result
local function open(text, config)
	config = config or {}
	config.method, config.text = config.method or "zh-hans-pinyin", text
	config.methods = config.methods or { config.method }
	config.onDone = function(typed) result = { typed } end
	result = nil
	local keyboard = PdIme.new(config)
	typing.settle(keyboard)
	return keyboard
end
local function times(keyboard, button, count)
	for _ = 1, count do press(keyboard, button) end
end
---Holds a button for a while. Only the first frame has the press itself.
local function hold(keyboard, button, frames)
	fake.pressed, fake.held = button, button
	keyboard:update(0)
	fake.pressed = nil
	for _ = 1, frames do keyboard:update(0) end
	fake.held = nil
	keyboard:update(0)
end
---Goes up until the cursor is in the text, as a player does.
local function enter(keyboard)
	for _ = 1, keyboard.keys.levels + 1 do
		if keyboard.inText then return end
		press(keyboard, "up")
	end
	assert(keyboard.inText, "up from the keys leads into the text")
end
local function whole(keyboard) return keyboard.text .. keyboard.after end

-- Every input method inserts at the front, in the middle, and at the end, and deletes there.
for method, ways in pairs({
	["zh-hans-pinyin"] = { text = "李逍遥", keys = "jian", character = "剑" },
	["zh-hant-zhuyin"] = { text = "李逍遙", keys = "ㄐㄧㄢˋ", character = "劍" },
	["zh-hant-pinyin"] = { text = "李逍遙", keys = "jian", character = "劍" },
	["ja-kana"] = { text = "さくら", keys = "はな", character = "花" },
	["ja-romaji"] = { text = "さくら", keys = "hana", character = "花" },
	["ko-2set"] = { text = "김철수", keys = "ㅎㅏㄴ", typed = "한" },
	["en"] = { text = "Bob", keys = "x", typed = "x" },
}) do
	local characters = { utf8.codepoint(ways.text, 1, -1) }
	local new = ways.character or ways.typed
	for place = 0, 3 do
		local keyboard = open(ways.text, { method = method })
		enter(keyboard)
		times(keyboard, "left", 3 - place)
		assert(keyboard.inText and utf8.len(keyboard.text) == place, method .. ": left goes one character at a time")
		press(keyboard, "down")
		assert(not keyboard.inText, method .. ": down goes back to the keys")
		typing.type(keyboard, ways.keys, ways.character)
		choose(keyboard, keyboard.words.accept)
		local expected = ""
		for index = 0, 3 do
			if index > 0 then expected = expected .. utf8.char(characters[index]) end
			if index == place then expected = expected .. new end
		end
		assert(result[1] == expected, method .. ": " .. tostring(result[1]) .. " instead of " .. expected)

		keyboard = open(ways.text, { method = method })
		enter(keyboard)
		times(keyboard, "left", 3 - place)
		press(keyboard, "b")
		if place > 0 then table.remove(characters, place) end
		assert(whole(keyboard) == utf8.char(table.unpack(characters)), method .. ": B deletes the character before the cursor, and nothing at the front")
		assert(not result and keyboard.inText, method .. ": the keyboard stays open, and the cursor in the text")
		characters = { utf8.codepoint(ways.text, 1, -1) }
	end
end

-- The cursor starts at the end, stops at both ends, and stays behind what is inserted.
local keyboard = open("一二三")
assert(keyboard.text == "一二三" and keyboard.after == "", "it starts at the end")
enter(keyboard)
press(keyboard, "right")
assert(keyboard.after == "", "right stops at the end")
hold(keyboard, "left", 60)
assert(keyboard.text == "" and keyboard.after == "一二三" and keyboard.inText, "holding left goes to the front and stops there")
press(keyboard, "right")
press(keyboard, "a")
assert(not keyboard.inText and whole(keyboard) == "一二三", "A goes back to the keys and types nothing")
typing.type(keyboard, "si", "四")
typing.type(keyboard, "wu", "五")
assert(keyboard.text == "一四五" and keyboard.after == "二三", "one character after the other")

-- Down and A go back to the key where the player was. Up goes on to the bottom row, where it led before.
for _, button in ipairs({ "down", "a" }) do
	keyboard = open("一")
	while keyboard.key.level < keyboard.keys.levels do press(keyboard, "up") end
	local key = keyboard.key
	press(keyboard, "up")
	assert(keyboard.inText and keyboard.key == key)
	press(keyboard, button)
	assert(not keyboard.inText and keyboard.key == key, button .. " goes back to the same key")
end
keyboard = open("")
while keyboard.key.level < keyboard.keys.levels do press(keyboard, "up") end
press(keyboard, "up")
assert(not keyboard.inText and keyboard.key.level == 0, "without text, up leads to the bottom row at once")
local bottom = keyboard.key.x
keyboard = open("一")
enter(keyboard)
press(keyboard, "up")
assert(not keyboard.inText and keyboard.key.level == 0 and keyboard.key.x == bottom, "with text, one more up leads to the same place")
press(keyboard, "down")
assert(not keyboard.inText and keyboard.key.level == keyboard.keys.levels, "down from the bottom row goes to the top row of keys, as before")

-- Whoever is typing a character has to finish it first. Korean is text already, so the cursor goes behind it.
keyboard = open("一")
typing.type(keyboard, "ji")
times(keyboard, "up", 8)
assert(not keyboard.inText and keyboard.pick and keyboard.typed == "ji", "up picks a character for pinyin")
keyboard = open("あ", { method = "ja-romaji" })
typing.type(keyboard, "k")
for _, key in ipairs(keyboard.keys) do assert(not (key.action == "accept" and keyboard.usable[key]), "a lone k is no text, so nobody can accept it") end
for _ = 1, 8 do
	press(keyboard, "up")
	assert(not keyboard.inText and keyboard.typed == "k", "nor lose it by going into the text")
end
keyboard = open("", { method = "ko-2set" })
typing.type(keyboard, "ㅎㅏㄴ")
enter(keyboard)
press(keyboard, "right")
assert(keyboard.text == "" and keyboard.typed == "ㅎㅏㄴ", "한 stays open until the cursor moves")
press(keyboard, "left")
assert(keyboard.text == "" and keyboard.typed == "" and keyboard.after == "한", "then it is finished, even as the first syllable")
press(keyboard, "down")
typing.type(keyboard, "ㄷㅐ")
choose(keyboard, keyboard.words.accept)
assert(result[1] == "대한", "and typing goes on before it")

-- Passing through the text leaves an open syllable as it is: on to the bottom row, or back down after one press too many.
local function syllable(before, button, after)
	keyboard = open("가나", { method = "ko-2set" })
	enter(keyboard)
	press(keyboard, "left")
	press(keyboard, "down")
	typing.type(keyboard, before)
	enter(keyboard)
	press(keyboard, button)
	assert(not keyboard.inText)
	if after == "b" then press(keyboard, "b") else typing.type(keyboard, after) end
	choose(keyboard, keyboard.words.accept)
	return result[1]
end
for _, case in ipairs({ { "ㅆ", "up", "ㅡ", "쓰" }, { "ㄲ", "up", "ㅜ", "꾸" }, { "ㄱㅏ", "down", "ㄴ", "간" }, { "ㄱㅏ", "a", "ㄴ", "간" }, { "ㄱㅏㄴ", "down", "b", "가" }, { "ㄱㅏㄴ", "up", "ㅏ", "가나" } }) do
	local typed = syllable(case[1], case[2], case[3])
	assert(typed == "가" .. case[4] .. "나", case[1] .. ", through the text, " .. case[3] .. ": " .. typed)
end
-- In the text, B deletes an open syllable letter by letter, as on the keys, and then whole characters.
keyboard = open("가", { method = "ko-2set" })
typing.type(keyboard, "ㄴㅏ")
enter(keyboard)
press(keyboard, "b")
assert(whole(keyboard) == "가" and keyboard.typed == "ㄴ" and keyboard.inText)
times(keyboard, "b", 2)
assert(whole(keyboard) .. keyboard.typed == "" and not keyboard.inText and not result)
typing.type(keyboard, "ㄴㅏ")
enter(keyboard)
press(keyboard, "b")
assert(keyboard.typed == "ㄴ" and keyboard.inText, "an open syllable alone is text enough")
press(keyboard, "b")
assert(keyboard.typed == "" and not keyboard.inText and not result, "no cursor in an empty text, after an open syllable either")

-- Holding B stops at the front and never closes the keyboard. Without any text left, the cursor is back on the keys.
keyboard = open("一二三四")
enter(keyboard)
times(keyboard, "left", 2)
hold(keyboard, "b", 90)
assert(keyboard.text == "" and keyboard.after == "三四" and keyboard.inText and not result, "what stands after the cursor stays")
press(keyboard, "b")
press(keyboard, "down")
press(keyboard, "b")
assert(whole(keyboard) == "三四" and not result, "B does nothing at the front, on the keys too")
enter(keyboard)
hold(keyboard, "right", 60)
hold(keyboard, "b", 90)
assert(whole(keyboard) == "" and not keyboard.inText and not result, "an empty text has no place for a cursor")
press(keyboard, "b")
assert(result and result[1] == nil, "then B cancels, as before")

-- Pages and input methods come and go, the cursor stays.
keyboard = open("ab", { methods = { "zh-hans-pinyin", "ko-2set" } })
enter(keyboard)
press(keyboard, "left")
press(keyboard, "down")
choose(keyboard, "abc")
choose(keyboard, "x")
choose(keyboard, "123")
choose(keyboard, "7")
choose(keyboard, "拼音")
choose(keyboard, "拼音")
press(keyboard, "down")
press(keyboard, "a")
keyboard:update(0)
assert(keyboard.method.id == "ko-2set")
typing.type(keyboard, "ㅎㅏㄴ")
choose(keyboard, "abc")
assert(keyboard.text == "ax7한" and keyboard.after == "b", "all of it goes to the same place")

-- No space at the front, neither typed nor left over.
local function canSpace()
	for _, key in ipairs(keyboard.keys) do if key.action == "space" then return keyboard.usable[key] end end
end
keyboard = open("a b")
assert(canSpace(), "a space at the end")
enter(keyboard)
times(keyboard, "left", 3)
assert(not canSpace(), "none at the front")
press(keyboard, "right")
assert(canSpace(), "one after a character")
press(keyboard, "b")
choose(keyboard, keyboard.words.accept)
assert(result[1] == "b", "a space does not become the first character")

-- A new first word keeps the space behind it, as in the middle of a text.
for text, expected in pairs({ ["Li Bai"] = { 4, 2, "Du", "Du Bai" }, ["A Li Bai"] = { 4, 2, "x", "A x Bai" }, ["Li  Bai"] = { 5, 2, "", "Bai" }, ["a b c"] = { 0, 5, "", "" } }) do
	for _, detour in ipairs({ false, true }) do
		keyboard = open(text, { method = "en", minLength = 0 })
		enter(keyboard)
		times(keyboard, "left", expected[1])
		times(keyboard, "b", expected[2])
		-- Moving over the space and back changes nothing.
		if detour and keyboard.inText then
			press(keyboard, "right")
			press(keyboard, "left")
		end
		if keyboard.inText then press(keyboard, "down") end
		for letter in expected[3]:gmatch(".") do
			if letter:match("%u") then
				choose(keyboard, "ABC")
				choose(keyboard, letter)
				choose(keyboard, "abc")
			else
				choose(keyboard, letter)
			end
		end
		choose(keyboard, keyboard.words.accept)
		assert(result[1] == expected[4], text .. ": " .. tostring(result[1]) .. " instead of " .. expected[4])
	end
end
-- What is typed behind such a space does not start with it either.
keyboard = open("a b", { method = "en" })
enter(keyboard)
times(keyboard, "left", 2)
press(keyboard, "b")
press(keyboard, "right")
press(keyboard, "down")
assert(not canSpace() and keyboard.usable[keyboard.keys[#keyboard.keys]], "no second space, and the rest is still a text")
choose(keyboard, "x")
choose(keyboard, keyboard.words.accept)
assert(result[1] == "xb")
-- Spaces alone are no text: they do not count as one character, and B cancels.
keyboard = open("a b", { method = "en" })
enter(keyboard)
press(keyboard, "b")
press(keyboard, "left")
press(keyboard, "b")
assert(whole(keyboard) == "" and not keyboard.inText and not result)
press(keyboard, "b")
assert(result and result[1] == nil)
keyboard = open("a bc", { method = "en", minLength = 3 })
enter(keyboard)
times(keyboard, "left", 3)
press(keyboard, "b")
typing.settle(keyboard)
assert(whole(keyboard) == " bc" and not keyboard.usable[keyboard.keys[#keyboard.keys]], "the shortest text counts what the game gets")

-- The whole text counts towards both lengths, and the game measures the whole text.
local seen = {}
keyboard = open("一二三", { maxLength = 4, minLength = 4, measure = function(text)
	seen[text] = true
	return utf8.len(text)
end })
enter(keyboard)
times(keyboard, "left", 2)
press(keyboard, "down")
typing.type(keyboard, "si", "四")
assert(seen["一四二三"] and whole(keyboard) == "一四二三", "the game sees the text as it will be")
for _, key in ipairs(keyboard.keys) do assert(not (key.text and keyboard.usable[key]), "a full text takes nothing in the middle either") end
assert(keyboard.key.action == "accept", "and leads to accept")
enter(keyboard)
press(keyboard, "b")
typing.settle(keyboard)
assert(not keyboard.usable[keyboard.keys[#keyboard.keys]], "the shortest text counts on both sides of the cursor")
press(keyboard, "down")
assert(keyboard.key.level == keyboard.keys.levels and keyboard.key.text, "with room again, down leads to the letters and not to accept")
for id, text in pairs({ ["ko-2set"] = "한", ["ja-kana"] = "はな", ["ja-romaji"] = "はな", ["zh-hans-pinyin"] = "一" }) do
	local limit = #text * 2 + 3
	keyboard = open(text .. text, { method = id, maxLength = limit, measure = string.len })
	enter(keyboard)
	press(keyboard, "left")
	press(keyboard, "down")
	while not keyboard.inText and keyboard.key.text do
		press(keyboard, "a")
		assert(#whole(keyboard) + #keyboard.whole <= limit, id .. " goes over the limit in the middle")
		if keyboard.pick or keyboard.typed == "" then break end
	end
end

-- The crank moves the cursor too, as far as it is turned in one frame.
keyboard = open("一二三四五")
enter(keyboard)
keyboard:update(-24 * 3)
assert(keyboard.text == "一二", "three steps back")
keyboard:update(24)
assert(keyboard.text == "一二三", "one step on")
keyboard:update(-24 * 50)
assert(keyboard.text == "" and keyboard.inText, "no further than the front")

-- However long the text is, its part around the cursor shows, and the caret stands between the two halves.
local function caretOf()
	local pieces, caret = {}, nil
	fake.onDrawText = function(text, font, x, y)
		if y == keyboard.layout.textY + keyboard.lineY then table.insert(pieces, { x = x, right = x + font:getTextWidth(text) }) end
	end
	fake.onFillRect = function(x, y, width, height) if height > 10 then caret = { x = x, width = width, y = y, height = height } end end
	keyboard:draw()
	fake.onDrawText, fake.onFillRect = nil, nil
	if keyboard.text == "" then return caret, nil, pieces[1] end
	return caret, pieces[1], pieces[2]
end
for _, length in ipairs({ 3, 25, 26, 27, 40, 90 }) do
	keyboard = open(("字"):rep(length), { maxLength = 90 })
	assert(not caretOf(), "at the end, nothing looks different from before")
	enter(keyboard)
	local left, right = keyboard.layout.left, keyboard.layout.left + keyboard.textWidth
	for place = length, 0, -1 do
		local caret, before, after = caretOf()
		assert(caret, "the caret shows while the cursor is in the text")
		assert(caret.x >= left - 4 and caret.x + caret.width <= right + 4, length .. " characters, at " .. place .. ": the caret is out of sight at " .. caret.x)
		assert(caret.y > keyboard.layout.y + 26 and caret.y + caret.height <= keyboard.layout.candidatesY, "the caret stays on its line")
		assert(not before == (place == 0) and (not before or math.abs(before.right - caret.x) <= 4), "the caret stands behind the first half")
		assert(not after == (place == length) and (not after or math.abs(after.x - caret.x) <= 4), "and before the second one")
		-- The line is never emptier than it has to be.
		local start, stop = (before or after).x, (after or before).right
		assert(start <= left + 4 and (start >= left or stop >= right - 4), length .. " characters, at " .. place .. ": from " .. start .. " to " .. stop)
		press(keyboard, "left")
	end
	press(keyboard, "down")
	assert(caretOf(), "on the keys, the caret still shows where the next character goes")
end

-- In the text, the caret blinks, and everything else stays where it is. On the keys, it keeps still.
keyboard = open("一二三")
enter(keyboard)
press(keyboard, "left")
---The frames until the caret comes or goes. What stands behind it must not move.
local function untilCaret(shows)
	local _, _, after = caretOf()
	for frame = 1, 60 do
		keyboard:update(0)
		local caret, _, now = caretOf()
		assert(now.x == after.x, "the text does not move while the caret blinks")
		if (caret ~= nil) == shows then return frame end
	end
	error("the caret does not blink")
end
untilCaret(false)
local off = untilCaret(true)
assert(off == untilCaret(false) and off == 15, "half a second each at 30 frames per second, not " .. off)
for button, change in pairs({ left = 0, right = 0, b = 0, [""] = -24 }) do
	keyboard = open("一二三四五")
	enter(keyboard)
	times(keyboard, "left", 2)
	untilCaret(false)
	fake.pressed, fake.held = button, button
	keyboard:update(change)
	fake.pressed, fake.held = nil, nil
	assert(caretOf(), "the caret shows at once when it moves or deletes: " .. button)
	for _ = 1, 14 do keyboard:update(0) end
	assert(caretOf(), "and stays for a while: " .. button)
end
press(keyboard, "down")
press(keyboard, "up")
untilCaret(false)
press(keyboard, "down")
assert(caretOf(), "on the keys, the caret shows, even if it was hidden a moment ago")
press(keyboard, "up")
assert(keyboard.inText and caretOf(), "the caret shows when the player comes back to the text")
press(keyboard, "down")
for _ = 1, 60 do
	keyboard:update(0)
	assert(caretOf(), "on the keys, the caret does not blink")
end

-- In the text, no key looks selected.
keyboard = open("一")
local filled
fake.onFillRoundRect = function() filled = true end
keyboard:draw()
assert(filled, "the cursor is on a key")
enter(keyboard)
filled = false
keyboard:draw()
fake.onFillRoundRect = nil
assert(not filled, "and on no key while it is in the text")

-- What is on the screen counts both halves too: B still deletes, the free places get no more, and only one key is inverted.
for place = 0, 3 do
	keyboard = open("一二三", { maxLength = 7 })
	enter(keyboard)
	times(keyboard, "left", 3 - place)
	press(keyboard, "down")
	local said, modes, slots = {}, {}, 0
	fake.onDrawText = function(text)
		said[text] = true
		modes[text] = fake.state.mode
	end
	fake.onDrawLine = function(x, y, endX) if y > keyboard.layout.textY and y < keyboard.layout.candidatesY and endX > x then slots = slots + 1 end end
	keyboard:draw()
	fake.onDrawText, fake.onDrawLine = nil, nil
	assert(said[keyboard.words.delete] and not said["返回"], "B does not say that it cancels while there is text")
	assert(slots == 4, "four places are free, wherever the cursor is, not " .. slots)
	for _, key in ipairs(keyboard.keys) do
		if said[key.label] and key.label ~= keyboard.words.delete then assert(modes[key.label] == (key == keyboard.key and "inverted" or "copy"), key.label .. " is drawn " .. modes[key.label]) end
	end
end
