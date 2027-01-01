local fake, typing = ...
local press, choose = typing.press, typing.choose
local fonts = fake.fonts
local INTERFACES <const> = { "en", "zh-Hans", "zh-Hant", "ja", "ko" }

local function shows(font, text, what)
	for _, codepoint in utf8.codes(text) do assert(font.widths[utf8.char(codepoint)], what .. ": the font cannot show " .. utf8.char(codepoint)) end
end

-- The default fonts show everything the keyboard says, and it fits its place.
local interface = fonts["pd-ime/fonts/interface"]
for _, language in ipairs(INTERFACES) do
	for name, word in pairs(PdIme.interfaces[language]) do
		shows(interface, word, language)
		assert(name == "title" or interface:getTextWidth(word) <= 49, word .. " is wider than a key")
	end
	for name in pairs(PdIme.interfaces.en) do assert(PdIme.interfaces[language][name], language .. " has no " .. name) end
end
for _, method in ipairs(PdIme.methods) do
	local font = fonts["pd-ime/fonts/" .. method.font]
	shows(font, method.sample .. method.key .. table.concat(method.rows or {}), method.id)
	shows(interface, method.name .. method.key .. (method.marks or ""), method.id)
	assert(font:getTextWidth(method.key) <= 40, method.key .. " leaves no room for the arrow")
	for _, language in ipairs(INTERFACES) do
		local name = method.names[language]
		assert(name or language == method.language, method.id .. " has no name in " .. language)
		shows(interface, name or "", method.id)
		assert(interface:getTextWidth(method.name .. (name or "")) <= 320, method.id .. ": the names run into each other in " .. language)
		if method.hints then
			shows(interface, method.hints[language], method.id)
			assert(interface:getTextWidth(method.hints[language]) <= 360, method.id .. ": the hint is too long in " .. language)
		end
	end
	-- Your own font tells by the sample which languages it has.
	for _, other in ipairs(PdIme.methods) do
		local otherFont = fonts["pd-ime/fonts/" .. other.font]
		assert(other.language == method.language or method.id == "en" or other.id == "en" or not otherFont.widths[method.sample], other.id .. " also has " .. method.sample)
	end
end

local done, switched
local function open(config)
	done, switched = nil, {}
	config = config or {}
	config.onDone = function(text) done = { text } end
	config.onSwitch = function(id) table.insert(switched, id) end
	local keyboard = PdIme.new(config)
	-- These tests look at the keyboard after the frame that opens it.
	keyboard.opened = true
	return keyboard
end
local function methodKey(keyboard)
	for _, key in ipairs(keyboard.keys) do if key.list ~= nil then return key end end
end
---Opens the list with the D-pad and A, goes to a method, and picks it.
local function switch(keyboard, id)
	choose(keyboard, keyboard.method.key)
	assert(keyboard.list, "the key opens the list")
	for _ = 1, #keyboard.methods do
		if keyboard.methods[keyboard.list].id == id then break end
		press(keyboard, "down")
	end
	press(keyboard, "a")
	assert(not keyboard.list and keyboard.method.id == id, "the list picks " .. id)
end
---What a frame draws: text -> font
local function drawn(keyboard)
	local texts = {}
	fake.onDrawText = function(text, font) texts[text] = font end
	keyboard:draw()
	fake.onDrawText = nil
	return texts
end

-- The list has every imported method, in order, and takes the text along.
local keyboard = open({ maxLength = 20 })
assert(keyboard.method.id == "zh-hans-pinyin", "the first import comes first")
typing.type(keyboard, "li", "李")
choose(keyboard, "拼音")
local texts = drawn(keyboard)
for _, method in ipairs(PdIme.methods) do assert(texts[method.name] == interface, method.name .. " is in the list") end
assert(texts["输入法"] and texts["返回"] and texts["韩语（标准键盘）"], "in the language of the method")
assert(not texts["简体中文（拼音）"] and not texts["李"], "nothing else shows")
press(keyboard, "up")
assert(keyboard.list == #PdIme.methods, "up from the first goes to the last")
press(keyboard, "b")
assert(not keyboard.list and keyboard.text == "李" and not done and #switched == 0, "B only closes the list")
switch(keyboard, "ko-2set")
assert(math.abs(keyboard.key.x + keyboard.key.width / 2 - 200) <= 18, "after a switch, the cursor starts in the middle again")
typing.type(keyboard, "ㅎㅏㄴ")
switch(keyboard, "zh-hant-zhuyin")
assert(keyboard.text == "李한", "a syllable that is being typed stays")
typing.type(keyboard, "ㄌㄨㄥ")
switch(keyboard, "en")
assert(keyboard.text == "李한" and keyboard.page == "lower", "letters that are no character yet go")
choose(keyboard, "a")
choose(keyboard, "ABC")
choose(keyboard, "B")
switch(keyboard, "zh-hant-zhuyin")
typing.type(keyboard, "ㄌㄨㄥ", "龍")
choose(keyboard, "確定")
assert(done[1] == "李한aB龍", "one text from four methods, not " .. tostring(done[1]))
assert(table.concat(switched, " ") == "ko-2set zh-hant-zhuyin en zh-hant-zhuyin", "the game hears of every switch")

-- Picking the current method changes nothing, and holding B on the way out deletes nothing.
keyboard = open({ text = "李" })
typing.settle(keyboard)
choose(keyboard, "拼音")
press(keyboard, "a")
assert(#switched == 0 and not keyboard.list, "the current method again is no switch")
choose(keyboard, "拼音")
fake.pressed, fake.held = "b", "b"
keyboard:update(0)
fake.pressed = nil
for _ = 1, 60 do keyboard:update(0) end
fake.held = nil
assert(keyboard.text == "李" and not keyboard.list and not done, "B held after closing the list deletes nothing")
choose(keyboard, "拼音")
keyboard:update(24 * 2)
assert(keyboard.list == 3, "the crank goes through the list")
press(keyboard, "a")
assert(keyboard.method.id == "zh-hant-pinyin")

-- From another page, the key first goes back to its own, and the cursor to a letter.
choose(keyboard, "123")
choose(keyboard, "拼音")
assert(keyboard.page == "method" and not keyboard.list and keyboard.key.text, "back to the letters first")

-- Each character is drawn in a font that has it, also in a text and a title from the game.
keyboard = open({ method = "ko-2set", text = "李한a龍", title = "名字 A" })
typing.settle(keyboard)
texts = drawn(keyboard)
assert(texts["李"] == fonts["pd-ime/fonts/zh-hans"] and texts["한a"] == fonts["pd-ime/fonts/ko"] and texts["龍"] == fonts["pd-ime/fonts/zh-hant"], "the text needs three fonts")
assert(texts["名字"] == fonts["pd-ime/fonts/zh-hans"], "the title too")
for _ = 1, 3 do press(keyboard, "b") end
assert(keyboard.text == "李", "B takes back one character at a time")

-- A game can draw such a text the same way.
texts = {}
local at = {}
fake.onDrawText = function(text, font, x) texts[text], at[text] = font, x end
local width = PdIme.drawText("a李갑龍", 10, 0)
fake.onDrawText = nil
assert(texts["a"] == interface and texts["李"] == fonts["pd-ime/fonts/zh-hans"] and texts["갑"] == fonts["pd-ime/fonts/ko"] and texts["龍"] == fonts["pd-ime/fonts/zh-hant"], "four fonts")
assert(at["李"] == 10 + interface:getTextWidth("a") and at["龍"] == 10 + width - 12 and width > 36, "one after another")

-- The saved choice comes first, then the interface language, then the first import. A choice that is gone is no error.
assert(open({ method = "ko-2set" }).method.id == "ko-2set")
assert(open({ method = "gone" }).method.id == "zh-hans-pinyin")
PdIme.setInterface("zh-Hant")
assert(open().method.id == "zh-hant-zhuyin", "the interface language picks its first method")
assert(open({ method = "zh-hant-pinyin" }).method.id == "zh-hant-pinyin", "but the choice of the player wins")
PdIme.setInterface("fr")
keyboard = open()
assert(keyboard.method.id == "zh-hans-pinyin" and drawn(keyboard)["Cancel"], "English for a language without words")

-- The words change while the keyboard is open, and nothing typed is lost.
keyboard = open({ text = "李", maxLength = 20 })
typing.type(keyboard, "jia")
for _, language in ipairs(INTERFACES) do
	PdIme.setInterface(language)
	typing.settle(keyboard)
	assert(keyboard.typed == "jia" and keyboard.text == "李" and #keyboard.candidates > 5, "typing goes on in " .. language)
	texts = drawn(keyboard)
	assert(texts[PdIme.interfaces[language].cancel] and texts[PdIme.interfaces[language].delete], "the words are in " .. language)
	choose(keyboard, "拼音")
	texts = drawn(keyboard)
	assert(texts[PdIme.interfaces[language].title] and texts["English"], "the list is in " .. language)
	local name = PdIme.methods["ko-2set"].names[language]
	assert(name == nil or texts[name], "and so are the names")
	press(keyboard, "b")
end
PdIme.interfaces["vi"] = { cancel = "Thoat" }
PdIme.setInterface("vi")
keyboard = open()
texts = drawn(keyboard)
assert(texts["Thoat"], "a game can add a language")
assert(texts["Type pinyin, then pick a character."], "with English for the rest")
PdIme.interfaces["vi"] = nil
PdIme.setInterface(nil)

-- A game can shorten the list. With one method, there is none.
keyboard = open({ methods = { "ko-2set", "en" } })
assert(#keyboard.methods == 2 and keyboard.method.id == "ko-2set", "only these, in this order")
for id, page in pairs({ ["ko-2set"] = "method", ["en"] = "lower" }) do
	keyboard = open({ methods = { id } })
	assert(keyboard.page == page and methodKey(keyboard).list == false)
	for place in pairs(typing.places(keyboard)) do assert(place.list == nil, "nothing to switch to") end
end
local ok, message = pcall(open, { methods = { "ja" } })
assert(not ok and message:find('import "pd-ime/ja"', 1, true), "the error says what to import")

-- Your own font: languages it lacks are not in the list, and the rest is drawn in it.
local own = fake.font("pd-ime/fonts/zh-hans.fnt")
keyboard = open({ font = own })
typing.settle(keyboard)
local ids = {}
for _, method in ipairs(keyboard.methods) do table.insert(ids, method.id) end
assert(table.concat(ids, " ") == "zh-hans-pinyin en", "the font has no Korean and hardly any Traditional Chinese, not " .. table.concat(ids, " "))
choose(keyboard, "拼音")
texts = drawn(keyboard)
assert(texts["简体中文 · 拼音"] == interface and texts["输入法"] == own, "the languages' own names stay in the default font")
keyboard = open({ font = own, methods = { "zh-hans-pinyin", "ko-2set" } })
typing.settle(keyboard)
assert(#keyboard.methods == 1 and methodKey(keyboard).list == false, "one method left means no list")

-- With your own font, the keyboard never starts in a language that it lacks, whatever the player chose before.
local korean = fake.font("pd-ime/fonts/ko.fnt")
for _, case in ipairs({
	{ own, "zh-hans-pinyin", method = "ko-2set" },
	{ own, "zh-hans-pinyin", interface = "ko" },
	{ own, "en", method = "ko-2set", interface = "en" },
	{ korean, "ko-2set" },
	{ korean, "en", method = "en" },
	{ korean, "zh-hans-pinyin", methods = { "zh-hans-pinyin", "zh-hant-zhuyin" } }, -- none shows, so the first one stays
}) do
	PdIme.setInterface(case.interface)
	keyboard = open({ font = case[1], method = case.method, methods = case.methods })
	assert(keyboard.method.id == case[2], "it starts with " .. keyboard.method.id .. ", not " .. case[2])
	typing.settle(keyboard)
	assert(keyboard.method.id == case[2] and #switched == 0, "and stays there")
end
PdIme.setInterface(nil)

-- Words that a game changes reach the keys of the next keyboard.
PdIme.setInterface("en")
for name, word in pairs({ accept = "Save", cancel = "Stop", space = "Gap" }) do
	open()
	local usual = PdIme.interfaces.en[name]
	PdIme.interfaces.en[name] = word
	texts = drawn(open({ text = "a" }))
	assert(texts[word] and not texts[usual], "the key says " .. word)
	PdIme.interfaces.en[name] = usual
	assert(drawn(open({ text = "a" }))[usual], "and " .. usual .. " again")
end

---Fails if two texts of a frame touch, or a word leaves its key.
local function proveApart(keyboard, what)
	local spans = {}
	fake.onDrawText = function(text, font, x, y)
		local span = { text = text, left = x, right = x + font:getTextWidth(text), y = y + font:getHeight() / 2 }
		for _, other in ipairs(spans) do
			assert(math.abs(other.y - span.y) >= 8 or other.right < span.left or span.right < other.left, what .. ": " .. other.text .. " touches " .. text)
		end
		assert(span.left >= 4 and span.right <= 395, what .. ": " .. text .. " leaves the screen")
		table.insert(spans, span)
	end
	keyboard:draw()
	fake.onDrawText = nil
	for _, key in ipairs(keyboard.keys) do
		local right = key.textX + key.font:getTextWidth(key.label) + (key.list and 9 or 0)
		-- The frame around the open page needs room too.
		local margin = key.level == 0 and 4 or 1
		assert(key.textX >= key.x + margin and right <= key.x + key.width - margin, what .. ": " .. key.label .. " leaves its key")
	end
end
-- Your own font may be larger than the default one.
local large = fake.font("pd-ime/fonts/ko.fnt")
for _, name in ipairs({ "zh-hans", "zh-hant", "interface" }) do
	for character, width in pairs(fonts["pd-ime/fonts/" .. name].widths) do large.widths[character] = width end
end
for character, width in pairs(large.widths) do large.widths[character] = math.ceil(width * 5 / 3) end
function large:getHeight() return 22 end
for _, language in ipairs(INTERFACES) do
	PdIme.setInterface(language)
	for _, method in ipairs(PdIme.methods) do
		keyboard = open({ font = large, method = method.id, text = "a" })
		typing.settle(keyboard)
		proveApart(keyboard, language .. ", " .. method.id)
		local bottom = {}
		for _, key in ipairs(keyboard.keys) do if key.level == 0 then bottom[key.font] = true end end
		assert(next(bottom, next(bottom)) == nil, "the bottom row has one size")
	end
	for index = 1, #PdIme.methods do
		keyboard.list = index
		proveApart(keyboard, "the list in " .. language)
	end
end
keyboard = open({ font = large, method = "zh-hans-pinyin", text = ("一"):rep(9) })
typing.type(keyboard, "yi")
fake.onDrawText = function(text, _, x) assert(not text:find("^%d+/%d+$") or x >= 20 + keyboard.textWidth + 4, "the text leaves room for the page number") end
keyboard:draw()
fake.onDrawText = nil
PdIme.setInterface("zh-Hans")
keyboard = open({ font = large, methods = { "zh-hans-pinyin" } })
for _, key in ipairs(keyboard.keys) do assert(key.font == large, key.label .. " fits, so it stays in your own font") end
PdIme.setInterface(nil)

-- The small font only stands in if it has every letter: a word that runs wide is better than one with gaps.
large.widths["ç"] = 10
PdIme.interfaces["pt"] = { space = "Espaço" }
PdIme.methods["ko-2set"].names["pt"] = ("Coreaço "):rep(4)
PdIme.setInterface("pt")
keyboard = open({ font = large, method = "ko-2set", text = "a" })
typing.settle(keyboard)
assert(drawn(keyboard)["Espaço"] == large, "a key keeps the letters that the small font lacks")
choose(keyboard, "한글")
assert(drawn(keyboard)[("Coreaço "):rep(4)] == large, "and so does the list")
PdIme.interfaces["pt"], PdIme.methods["ko-2set"].names["pt"], large.widths["ç"] = nil, nil, nil
PdIme.setInterface(nil)

-- Without maxLength, the longest text is the same whatever method comes first.
for name, measure in pairs({ bytes = string.len, pixels = function(text) return interface:getTextWidth(text) end, characters = utf8.len }) do
	local lengths = {}
	for _, method in ipairs(PdIme.methods) do lengths[open({ method = method.id, measure = measure }).maxLength] = method.id end
	assert(next(lengths, next(lengths)) == nil, "the longest text in " .. name .. " depends on the first method")
end
assert(open({ method = "en", measure = string.len }).maxLength == 69, "a line of Chinese")

-- A long list scrolls and always shows its cursor.
local many = {}
for index = 1, 12 do
	local id = "test-" .. index
	PdIme.addMethod({ id = id, language = "en", font = "interface", key = "T", name = id, names = { en = id }, sample = "n" })
	table.insert(many, id)
end
keyboard = open({ methods = many })
choose(keyboard, "T")
for index = 1, 13 do
	texts = drawn(keyboard)
	local count = 0
	for text in pairs(texts) do count = count + (text:find("^test") and 1 or 0) end
	assert(count == 7 and texts["test-" .. (index - 1) % 12 + 1], "seven at a time, with the cursor on " .. index)
	press(keyboard, "down")
end
for _ = 1, 12 do PdIme.methods[table.remove(PdIme.methods).id] = nil end

-- A font that was not imported is an error, not a blank screen.
PdIme.addMethod({ id = "lost", language = "en", font = "lost", key = "L", name = "L", names = { en = "L" }, sample = "n" })
ok, message = pcall(open, { method = "lost" })
assert(not ok and message:find('import "pd-ime/fonts/lost"', 1, true), "the error says which font")
PdIme.methods[table.remove(PdIme.methods).id] = nil

-- A method of a game's own may show text in Latin letters. It stays and can be accepted, like the syllables of Korean.
PdIme.addMethod({ id = "own", language = "en", font = "interface", key = "O", name = "O", names = { en = "O" }, sample = "a", rows = { "an" }, direct = true, read = function(typed) return typed end })
keyboard = open({ method = "own", methods = { "own" } })
typing.type(keyboard, "an")
choose(keyboard, "123")
assert(keyboard.text == "an", "another page keeps it")
choose(keyboard, "O")
typing.type(keyboard, "na")
choose(keyboard, "OK")
assert(done[1] == "anna")
PdIme.methods[table.remove(PdIme.methods).id] = nil

-- When the words change under an open keyboard, the cursor stays on its key, in the bottom row too.
PdIme.setInterface("ja")
keyboard = open({ method = "ja-kana", text = "a" })
typing.settle(keyboard)
for _, key in ipairs(keyboard.keys) do if key.action == "cancel" then keyboard.key = key end end
local letter = keyboard.keys[1]
PdIme.setInterface("en")
keyboard:update(0)
assert(keyboard.key.action == "cancel" and keyboard.key.label == "Cancel" and keyboard.keys[1] == letter, "only the words change")
assert(drawn(keyboard)["Space"] and not drawn(keyboard)["空白"])
PdIme.setInterface(nil)
