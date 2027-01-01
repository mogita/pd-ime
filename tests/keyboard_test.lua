local fake, typing = ...
local press, choose = typing.press, typing.choose

local result
local function open(text, config)
	config = config or {}
	config.method, config.text = config.method or "zh-hans-pinyin", text
	config.methods = { config.method }
	config.onDone = function(typed) result = { typed } end
	result = nil
	local keyboard = PdIme.new(config)
	-- These tests look at the keyboard after the frame that opens it.
	keyboard.opened = true
	return keyboard
end
-- Letters count one and Chinese two, as in games that measure names by width.
local function widths(text)
	local width = 0
	for _, codepoint in utf8.codes(text) do width = width + (codepoint < 0x100 and 1 or 2) end
	return width
end

local keyboard = open("剑绿")
choose(keyboard, "abc")
choose(keyboard, "a")
choose(keyboard, "ABC")
choose(keyboard, "Z")
choose(keyboard, "空格")
choose(keyboard, "123")
choose(keyboard, "7")
assert(keyboard.text == "剑绿aZ 7", "Chinese, letters, a space, and digits mix in one text")
choose(keyboard, "确定")
assert(result[1] == "剑绿aZ 7", "accepting gives the text")

-- B takes back a letter, then a whole character, and leaves only on a fresh press.
keyboard = open("侠")
choose(keyboard, "h")
choose(keyboard, "e")
press(keyboard, "b")
assert(keyboard.typed == "h" and keyboard.text == "侠", "B takes back the last letter first")
fake.pressed, fake.held = "b", "b"
keyboard:update(0)
fake.pressed = nil
for _ = 1, 90 do keyboard:update(0) end
assert(keyboard.typed == "" and keyboard.text == "" and result == nil, "holding B empties the text and stops there")
fake.held = nil
keyboard:update(0)
press(keyboard, "b")
assert(result and result[1] == nil, "B on an empty text cancels")

-- A full text leaves only the way out, and half a character never fits.
local byWidth = { maxLength = 14, measure = widths }
keyboard = open("一二三四五六", byWidth)
typing.type(keyboard, "qi", "七")
assert(keyboard.text == "一二三四五六七" and keyboard.key.action == "accept", "the last character leads to accept")
keyboard = open("1234567890123", byWidth)
assert(keyboard.key.action == "accept", "room for one letter takes no Chinese character")
choose(keyboard, "abc")
choose(keyboard, "q")
assert(keyboard.text == "1234567890123q", "but it takes a letter")
keyboard = open("")
for place in pairs(typing.places(keyboard)) do assert(place.action ~= "accept" and place.action ~= "space", "an empty text cannot be accepted") end
keyboard = open(("字"):rep(26))
assert(keyboard.maxLength == 26 and keyboard.key.action == "accept", "without a limit, the text ends where the line does")

-- Up never leaves the characters by accident; down does, after the last row.
keyboard = open("")
typing.type(keyboard, "yao")
assert(keyboard.pick == 1, "a syllable that cannot go on leads straight to its characters")
press(keyboard, "up")
assert(keyboard.pick == 1, "up on the first row stays")
for _ = 1, math.ceil(#keyboard.candidates / 10) do press(keyboard, "down") end
assert(keyboard.pick == nil and keyboard.key, "down after the last row goes back to the keys")

-- The crank goes through the letters, and through the characters once there are some.
keyboard = open("")
local before = keyboard.key
assert(before.text == "g", "the cursor starts in the middle")
keyboard:update(30)
assert(keyboard.key ~= before and keyboard.key.text, "the crank moves to the next letter")
keyboard:update(-30)
assert(keyboard.key == before, "and back")
typing.type(keyboard, "yi")
keyboard:update(24 * 3)
assert(keyboard.pick == 3 and keyboard.candidates[3] == "已", "the crank picks characters without the D-pad")
press(keyboard, "a")
assert(keyboard.text == "已", "A takes what the crank picked")

-- Your own font: only what it can show is on offer, whatever it draws in place of a missing character.
for _, replacement in ipairs({ false, 12, 9 }) do
	local font = fake.font("pd-ime/fonts/zh-hans.fnt")
	font.widths["剑"], font.widths[utf8.char(0xFFFD)] = nil, replacement or nil
	-- Every nou there is
	font.widths["耨"] = nil
	keyboard = open("", { font = font })
	typing.type(keyboard, "no")
	for _, key in ipairs(keyboard.keys) do assert(key.text ~= "u" or not keyboard.usable[key], "a syllable without a single character is a dead end") end
	keyboard = open("", { font = font })
	typing.type(keyboard, "jian")
	assert(keyboard.candidates[1] == "见" and #keyboard.candidates > 30, "the rest is still there")
	for _, character in ipairs(keyboard.candidates) do assert(character ~= "剑", "a missing character is not on offer") end
end

-- A syllable whose characters the font lacks is a dead end from its first letter on, however long it is.
local function newSparseFont()
	local font = fake.font("pd-ime/fonts/zh-hans.fnt")
	for syllable, characters in pairs(dofile("pd-ime/data/pinyin.lua").characters) do
		if syllable == "nuan" or syllable:sub(1, 1) == "r" then
			for _, codepoint in utf8.codes(characters) do font.widths[utf8.char(codepoint)] = nil end
		end
	end
	return font
end
local sparse = newSparseFont()
keyboard = open("", { font = sparse })
press(keyboard, "a") -- faster than the font can be asked
assert(keyboard.typed == "g", "a letter that leads on works at once")
local function letters(font, typed)
	keyboard = open("", { font = font })
	keyboard.typed = typed
	keyboard:_refresh()
	typing.settle(keyboard)
	local usable = {}
	for _, key in ipairs(keyboard.keys) do usable[key.text or ""] = keyboard.usable[key] end
	return usable
end
assert(letters(sparse, "").r == false and letters(sparse, "").n == true, "no character starts with r")
assert(letters(sparse, "nu").a == false and letters(sparse, "nu").o == true, "nua only leads to nuan")
local early = 0
for frames = 0, 3 do
	keyboard = open("", { font = newSparseFont() })
	for _, key in ipairs(keyboard.keys) do if key.text == "r" then keyboard.key = key end end
	for _ = 1, frames do keyboard:update(0) end
	if keyboard.key.text == "r" then
		early = early + 1
		press(keyboard, "a")
		assert(keyboard.typed == "" and keyboard.key.text ~= "r", "a dead end pressed that early does nothing")
	end
end
assert(early > 1, "the font is asked about r only after some frames")

-- When nothing can follow, the cursor goes straight to a character, and to no other key before. If the font lacks the first twelve, that takes a frame more, because one press must not ask about all of them.
local rare, offer = fake.font("pd-ime/fonts/zh-hans.fnt"), PdIme.methods["zh-hans-pinyin"].offer
for _, codepoint in ipairs({ utf8.codepoint(offer("yao"), 1, utf8.offset(offer("yao"), 13) - 1) }) do rare.widths[utf8.char(codepoint)] = nil end
keyboard = open("", { font = rare })
typing.type(keyboard, "ya")
for _, key in ipairs(keyboard.keys) do if key.text == "o" then keyboard.key = key end end
fake.pressed = "a"
keyboard:update(0)
fake.pressed = nil
assert(keyboard.key.text == "o" and not keyboard.pick, "it waits on the key")
keyboard:update(0)
assert(keyboard.pick == 1 and #keyboard.candidates > 0, "then it is on the first character")

-- Characters the font has not been asked about yet count for the number of pages.
keyboard = open("")
keyboard.typed = "yi"
keyboard:_refresh()
local function pages()
	local label
	fake.onDrawText = function(text) label = text:match("^1/%d+$") or label end
	keyboard:draw()
	fake.onDrawText = nil
	return tonumber(label:sub(3))
end
local first = pages()
typing.settle(keyboard)
assert(first >= pages() and pages() > 5, "it starts with " .. first .. " pages")

-- No limit, a huge one, and a font without the sample character all draw one line of places, not more.
for _, config in ipairs({ { maxLength = math.huge }, { maxLength = 500 }, {} }) do
	config.font = fake.font("pd-ime/fonts/zh-hans.fnt")
	if not config.maxLength then config.font.widths["们"] = nil end
	keyboard = open("一", config)
	assert(config.maxLength or keyboard.maxLength < 100, "the default limit is what fits on the line")
	fake.lines = 0
	keyboard:draw()
	assert(fake.lines > 5 and fake.lines < 40, "drawing takes " .. fake.lines .. " lines")
end

-- The keyboard neither uses what the game left for the next drawing nor leaves anything itself.
local graphics = playdate.graphics
local function clean()
	local state = fake.state
	return (state.offset or "0 0") == "0 0" and not state.stencil and (state.lineWidth or "1") == "1" and (state.stroke or "centered") == "centered" and state.mode ~= "white" and (state.tracking or "0") == "0"
end
for _, drawFrame in ipairs({ false, function()
	assert(clean() and not fake.state.clip, "your own frame starts clean too")
	graphics.setDrawOffset(3, 3)
	graphics.setLineWidth(9)
end }) do
	keyboard = open("一", { title = "T", drawFrame = drawFrame or nil })
	graphics.setDrawOffset(-120, -60)
	graphics.setClipRect(0, 0, 50, 50)
	graphics.setStencilPattern(0)
	graphics.setLineWidth(5)
	graphics.setFontTracking(6)
	graphics.setStrokeLocation(graphics.kStrokeOutside)
	graphics.setImageDrawMode(graphics.kDrawModeFillWhite)
	graphics.setColor(graphics.kColorWhite)
	local left, drawn = {}, 0
	for name, value in pairs(fake.state) do left[name] = value end
	fake.onDrawText = function(text)
		drawn = drawn + 1
		assert(clean(), "the game's drawing state reaches " .. text)
	end
	keyboard:draw()
	fake.onDrawText = nil
	assert(drawn > 20, "the keys are drawn")
	for name, value in pairs(left) do assert(fake.state[name] == value, "the game gets its " .. name .. " back") end
	fake.state = {}
end

-- The letter spacing of the game does not move the labels either.
local function places()
	local x = {}
	for _, key in ipairs(open("").keys) do table.insert(x, key.textX) end
	return table.concat(x, " ")
end
local usual = places()
open("", { method = "ko-2set" }) -- so the next one measures its keys again
graphics.setFontTracking(6)
assert(places() == usual, "the labels stay in the middle of their keys")
assert(graphics.getFontTracking() == 6, "the game keeps its letter spacing")
fake.state = {}

-- Two keyboards at the same time keep their own language.
local chinese = open("")
local korean = open("", { method = "ko-2set" })
typing.type(chinese, "ji")
assert(#chinese.candidates > 10, "the Chinese one still offers characters")
choose(chinese, "abc")
choose(chinese, "拼音")
choose(korean, "123")
choose(korean, "한글")

-- Nothing makes the text longer than the limit, however it is measured.
local font = fake.font("pd-ime/fonts/zh-hans.fnt")
local function pixels(text) return font:getTextWidth(text) end
font.widths["W"] = 9
keyboard = open(("一"):rep(4), { font = font, maxLength = 56, measure = pixels })
choose(keyboard, "ABC")
for _, key in ipairs(keyboard.keys) do assert(key.text ~= "W" or not keyboard.usable[key], "W is too wide") end
choose(keyboard, "A")
assert(pixels(keyboard.text) <= 56, "A is not")
keyboard = open("", { maxLength = 3, measure = string.len })
typing.type(keyboard, "e")
assert(#keyboard.candidates > 5, "characters of three bytes fit")
for _, character in ipairs(keyboard.candidates) do assert(#character <= 3, character .. " has too many bytes") end
keyboard = open("한", { method = "ko-2set", maxLength = 5, measure = string.len })
for _, key in ipairs(keyboard.keys) do assert(not (key.text and keyboard.usable[key]), "no letter fits in two bytes") end

-- The pages with letters and digits leave out what your font lacks as well.
font = fake.font("pd-ime/fonts/zh-hans.fnt")
font.widths["#"] = nil
keyboard = open("", { font = font })
choose(keyboard, "123")
for _, key in ipairs(keyboard.keys) do assert(key.text ~= "#" or not keyboard.usable[key], "the font has no #") end

-- What the crank turned before the keyboard opened does not count.
local turned = 170
local getCrankChange = playdate.getCrankChange
playdate.getCrankChange = function()
	local change = turned
	turned = 0
	return change
end
keyboard = open("")
before = keyboard.key
keyboard:update()
assert(keyboard.key == before, "the cursor stays in the middle")
turned = 30
keyboard:update()
assert(keyboard.key ~= before, "and the crank works from then on")
playdate.getCrankChange = getCrankChange

-- Everything draws, with the default frame and with your own.
for method, delete in pairs({ ["zh-hans-pinyin"] = "删除", ["ko-2set"] = "지우기" }) do
	for _, drawFrame in ipairs({ false, function() end }) do
		local said = {}
		keyboard = open("a", { method = method, title = "T", drawFrame = drawFrame or nil })
		keyboard:draw()
		press(keyboard, "a")
		fake.onDrawText = function(text) said[text] = true end
		keyboard:draw()
		fake.onDrawText = nil
		assert(said["T"] and said[delete], "the title and what B does show in every frame")
	end
end

-- OK waits for the shortest text, counted like the longest one.
local function accepts(text, config)
	keyboard = open(text, config)
	typing.settle(keyboard)
	return keyboard.usable[keyboard.keys[#keyboard.keys]]
end
assert(not accepts("") and accepts("一"), "one character without a setting")
assert(not accepts("一", { minLength = 2 }) and accepts("一二", { minLength = 2 }))
assert(not accepts("一", { minLength = 4, measure = string.len }) and accepts("一a", { minLength = 4, measure = string.len }), "in the same measure")
assert(accepts("", { minLength = 0 }) and not accepts("  ", { minLength = 0 }), "0 allows no text at all, but not only spaces")
assert(not accepts(("一"):rep(39), { minLength = 40 }))
typing.type(keyboard, "yi", "一")
choose(keyboard, "确定")
assert(result[1] == ("一"):rep(40), "the line does not end before the shortest text")
assert(not pcall(open, "", { minLength = 3, maxLength = 2 }), "no text could ever be right")

-- Whatever the size of the screen and whatever a game brings, everything keeps its place, and nothing touches.
local GAP <const> = 4
local interface = fake.fonts["pd-ime/fonts/interface"]
local system = playdate.graphics.getSystemFont()
playdate.graphics.getSystemFont = function() return system end
local function frameOf(width, height, config)
	local box, drawn, lines = nil, {}, {}
	config.width, config.height = width, height
	if config.framed then config.drawFrame = function(...) box = { ... } end end
	keyboard = open(config.text or "", config)
	typing.settle(keyboard)
	if config.typed then
		keyboard.typed = config.typed
		keyboard:_refresh()
		typing.settle(keyboard)
	end
	fake.onDrawText = function(text, font, x, y)
		table.insert(drawn, { text = text, x = x, right = x + font:getTextWidth(text), middle = y + font:getHeight() / 2, clip = fake.state.clip })
	end
	fake.onDrawLine = function(...) table.insert(lines, table.concat({ ... }, " ")) end
	keyboard:draw()
	fake.onDrawText, fake.onDrawLine = nil, nil
	return drawn, box, lines
end
local function find(drawn, text)
	for _, piece in ipairs(drawn) do if piece.text == text then return piece end end
	error("not drawn: " .. text)
end
for _, size in ipairs({ { 400, 240 }, { 480, 272 }, { 640, 360 }, { 1280, 800 } }) do
	local width, height = table.unpack(size)
	for _, method in ipairs(PdIme.methods) do
		for _, framed in ipairs({ false, true }) do
			local what = width .. " by " .. height .. ", " .. method.id .. (framed and ", own frame" or "")
			local drawn, box, lines = frameOf(width, height, { method = method.id, title = "T", framed = framed })
			local back = find(drawn, keyboard.words.cancel)
			local button = find(drawn, "Ⓑ")
			assert(back.x - button.right == GAP and button.middle == back.middle, what .. ": the button stands apart from its word")
			assert(find(drawn, "T").x == 20 and back.right == width - 20, what .. ": the title and the button end where the keys do")
			assert(not framed or table.concat(box, " ") == "4 4 " .. width - 8 .. " " .. height - 8, what .. ": your frame gets its place")
			assert(lines[1] == "4 30 " .. width - 5 .. " 30", what .. ": the line under the title")
			local left, right = width, 0
			for _, key in ipairs(keyboard.keys) do
				left, right = math.min(left, key.x), math.max(right, key.x + key.width)
				assert(key.textX >= key.x and key.textX + key.font:getTextWidth(key.label) <= key.x + key.width, what .. ": " .. key.label .. " leaves its key")
			end
			assert(left >= 20 and right <= width - 20 and math.abs(left - (width - right)) <= 4, what .. ": the keys stand in the middle, from " .. left .. " to " .. right)
			for index, one in ipairs(drawn) do
				assert(one.x >= 4 and one.right <= width - 4 and one.middle < height - 8, what .. ": " .. one.text .. " leaves the screen")
				for other = 1, index - 1 do
					other = drawn[other]
					assert(math.abs(one.middle - other.middle) >= 12 or one.x >= other.right or other.x >= one.right, what .. ": " .. one.text .. " touches " .. other.text)
				end
			end
		end
	end
	-- More room means more characters to pick from.
	frameOf(width, height, { typed = "yi" })
	assert(keyboard.candidateRows == 2 + (height - 240) // 26, "rows of characters at " .. height .. ": " .. keyboard.candidateRows)
end
local title = find(frameOf(400, 240, { title = ("long "):rep(30) }), ("long "):rep(30))
local clipX, _, clipWidth = title.clip:match("^(%S+) (%S+) (%S+)")
assert(clipX + clipWidth <= find(frameOf(400, 240, {}), "Ⓑ").x - GAP, "a long title ends before the button")
assert(not pcall(open, "", { width = 320, height = 240 }) and not pcall(open, "", { width = 400, height = 200 }), "too small a screen is an error, not a mess")

-- Measuring all keys and drawing them is too much for the frame that opens the keyboard. The keys follow with the first update, and everything else shows at once.
local opening = PdIme.new({ title = "名字", text = "李", maxLength = 8, onDone = function() end })
local function drawn()
	local texts = {}
	fake.onDrawText = function(text) texts[text] = true end
	opening:draw()
	fake.onDrawText = nil
	return texts
end
local texts = drawn()
assert(texts["名字"] and texts["李"] and not texts.g, "the title and the text show at once, the keys do not")
opening:update(0)
texts = drawn()
assert(texts["名字"] and texts["李"] and texts.g, "one frame later, the keys are there")
