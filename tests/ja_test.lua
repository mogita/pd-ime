local fake, typing = ...
local font, interface = playdate.graphics.font.new("pd-ime/fonts/ja"), playdate.graphics.font.new("pd-ime/fonts/interface")
local kanji, romaji = dofile("pd-ime/data/kanji.lua"), dofile("pd-ime/data/romaji.lua")

-- The keys for each kana, from the rules rather than from the methods
local CHART <const> = { [""] = {}, ["゛"] = { "うかきくけこさしすせそたちつてとはひふへほ", "ゔがぎぐげござじずぜぞだぢづでどばびぶべぼ" }, ["゜"] = { "はひふへほ", "ぱぴぷぺぽ" }, ["小"] = { "あいうえおかけつやゆよわ", "ぁぃぅぇぉゕゖっゃゅょゎ" } }
local function characters(text)
	local list = {}
	for _, codepoint in utf8.codes(text) do table.insert(list, utf8.char(codepoint)) end
	return list
end
local keysOf = { ["ja-kana"] = {}, ["ja-romaji"] = {} }
for mark, change in pairs(CHART) do
	local to = characters(change[2] or "")
	for index, from in ipairs(characters(change[1] or "")) do keysOf["ja-kana"][to[index]] = from .. mark end
end
for letters, kana in pairs(romaji.kana) do
	local known = keysOf["ja-romaji"][kana]
	if letters ~= "n" and (not known or #letters < #known or #letters == #known and letters < known) then keysOf["ja-romaji"][kana] = letters end
end
local function keysFor(id, text)
	local keys = ""
	for _, kana in ipairs(characters(text)) do keys = keys .. (keysOf[id][kana] or kana) end
	return keys
end

---Romaji as people write it: kya, kk for っ and another k, n for ん where nothing else is meant
---@param ti string How they write ち
local function romajiFor(text, ti)
	local kana, parts = characters(text), {}
	local index = 1
	while index <= #kana do
		local pair = keysOf["ja-romaji"][kana[index] .. (kana[index + 1] or "")]
		table.insert(parts, kana[index] == "ち" and not pair and ti or pair or keysOf["ja-romaji"][kana[index]] or kana[index])
		if kana[index] == "っ" then parts[#parts] = "っ" elseif kana[index] == "ん" then parts[#parts] = "ん" end
		index = index + (pair and 2 or 1)
	end
	for place = #parts, 1, -1 do
		local after = (parts[place + 1] or ""):match("^[a-z]") or ""
		if parts[place] == "っ" then parts[place] = after:find("[^aeioun]") and (after == "c" and "t" or after) or keysOf["ja-romaji"]["っ"] end
		if parts[place] == "ん" then parts[place] = after:find("[aeiouyn]") and "nn" or "n" end
	end
	return table.concat(parts)
end

---Presses keys by their labels, without walking there, and fails if one cannot be pressed.
local function press(keyboard, keys)
	for _, label in ipairs(characters(keys)) do
		local pressed = false
		for _, key in ipairs(keyboard.keys) do
			if key.text == label and keyboard.usable[key] then
				keyboard.key, keyboard.pick, pressed = key, nil, true
				keyboard:_press()
				break
			end
		end
		assert(pressed, keys .. ": cannot press " .. label .. " after " .. keyboard.typed)
	end
end

-- Twelve kanji such as 﨑 only exist among the second copies of others.
local ONLY_THERE <const> = "﨎﨏﨑﨓﨔﨟﨡﨣﨤﨧﨨﨩"

local KANA <const> = {}
for codepoint = 0x3041, 0x3096 do KANA[#KANA + 1] = utf8.char(codepoint) end

-- Room for everything, and then for one kanji, as a game may count it: by characters, by bytes, or by width with Latin letters half as wide
local function bytes(text) return #text end
local function halves(text) return select(2, text:gsub("[\0-\127]", "")) + select(2, text:gsub("[\xC2-\xF4]", "")) * 2 end
local ROOMS <const> = { { 20 }, { 1 }, { 4, bytes }, { 5, bytes }, { 3, halves } }

---The default font with only some of its kanji
---@param some string
local function fontWith(some)
	local few = fake.font("pd-ime/fonts/ja.fnt")
	for character in pairs(few.widths) do
		if utf8.codepoint(character) >= 0x3400 and utf8.codepoint(character) < 0xFE00 and not some:find(character, 1, true) then few.widths[character] = nil end
	end
	few.widths[utf8.char(0xFFFD)] = 12
	return few
end

---Fails if a way of typing ends with nothing to pick, to accept, or to type next.
---@param keyboard PdIme
---@param every number Looks at one way in so many
---@return number ways
local function proveNoDeadEnd(keyboard, every)
	local read = keyboard.method.read
	local seen, queue = { [""] = true }, { "" }
	for index, typed in ipairs(queue) do
		if index < 60 or index % every == 0 then
			keyboard.typed = typed
			keyboard:_refresh()
			typing.settle(keyboard)
			local goesOn = #keyboard.candidates > 0 or keyboard.usable[keyboard.keys[#keyboard.keys]]
			for _, key in ipairs(keyboard.keys) do
				if key.text and keyboard.usable[key] then
					goesOn = true
					local _, _, rest = read(typed .. key.text)
					if not seen[rest] then
						seen[rest] = true
						table.insert(queue, rest)
					end
				end
			end
			assert(goesOn, typed .. " is a dead end")
		end
	end
	return #queue
end

for _, id in ipairs({ "ja-kana", "ja-romaji" }) do
	local result
	local function open(options)
		options.method, options.onDone = id, function(text) result = text or "canceled" end
		return PdIme.new(options)
	end

	-- Every hiragana, as itself and as katakana
	local typable = {}
	for index, kana in ipairs(KANA) do
		-- The romaji table goes straight to ヵ and ヶ.
		if not (id == "ja-romaji" and (kana == "ゕ" or kana == "ゖ")) then
			local keyboard = open({ maxLength = 1 })
			press(keyboard, keysFor(id, kana))
			assert(keyboard.shown == kana, id .. " cannot type " .. kana)
			assert(keyboard.candidates[1] == kana and keyboard.candidates[2] == utf8.char(0x30A0 + index), id .. " does not offer " .. kana .. " in katakana")
			typable[kana], typable[keyboard.candidates[2]] = true, true
		end
	end
	if id == "ja-romaji" then
		for letters, kana in pairs({ xka = "ヵ", xke = "ヶ" }) do
			local keyboard = open({})
			press(keyboard, letters)
			assert(keyboard.shown == kana)
			typable[kana] = true
		end
		-- These two are only the way to ヵ and ヶ on the kana chart.
		typable["ゕ"], typable["ゖ"] = true, true
	end
	-- Every reading, with exactly its kanji that the font has, and the same in the last free place, where the reading itself is too long
	for _, room in ipairs(ROOMS) do
		local maxLength, measure = room[1], room[2]
		local keyboard = open({ maxLength = maxLength, measure = measure })
		for reading, list in pairs(kanji.characters) do
			local wanted = {}
			for _, character in ipairs(characters(list)) do
				assert(utf8.codepoint(character) < 0xF900 or utf8.codepoint(character) > 0xFAFF or ONLY_THERE:find(character, 1, true), reading .. " offers a second " .. character)
				if font.widths[character] and (measure or utf8.len)(character) <= maxLength then table.insert(wanted, character) end
			end
			if maxLength == 20 or #wanted > 0 then
				keyboard.text, keyboard.typed = "", ""
				keyboard:_refresh()
				-- As people write it: ryu has no room for りゅ after r, where り and a small ゅ would have been pressed one by one
				press(keyboard, measure and id == "ja-romaji" and romajiFor(reading, "chi") or keysFor(id, reading))
				assert(keyboard.shown == reading, id .. " types " .. keyboard.shown .. " instead of " .. reading)
				while keyboard.unchecked ~= "" do keyboard:_check() end
				local offered = table.concat(keyboard.candidates, "", #keyboard.long + 1)
				assert(offered == table.concat(wanted), reading .. " offers " .. offered)
				assert(maxLength > 1 or measure or #keyboard.long == (utf8.len(reading) == 1 and (reading == "ー" and 1 or 2) or 0), reading .. " is too long as text")
				for _, character in ipairs(wanted) do typable[character] = true end
				for _, ti in ipairs(maxLength == 1 and id == "ja-romaji" and { "ti", "chi" } or {}) do
					keyboard.typed = ""
					keyboard:_refresh()
					press(keyboard, romajiFor(reading, ti))
					assert(keyboard.shown == reading, romajiFor(reading, ti) .. " is " .. keyboard.shown .. " instead of " .. reading)
				end
			end
		end
	end

	-- With one place left, no way is a dead end, in a font with few kanji neither.
	assert(proveNoDeadEnd(open({ maxLength = 1 }), 1) > 2000)
	proveNoDeadEnd(open({ maxLength = 4, measure = bytes }), 20)
	proveNoDeadEnd(open({ maxLength = 1, font = fontWith("日一本真郎光") }), 20)
	-- Most kanji may also be wider than kana, and then they have no room either.
	proveNoDeadEnd(open({ maxLength = 1, measure = function(text) return utf8.len(text) + select(2, text:gsub("[\xE6-\xE9]", "")) end }), 20)

	-- A press can be faster than the font. Where nothing goes on, A does nothing, and only B takes the last kana back.
	keyboard = open({ text = "さくら", maxLength = 4, font = fontWith("日一本真郎光") })
	for _ = 1, 30 do keyboard:update(0) end
	local function usableKeys()
		local labels = ""
		for _, key in ipairs(keyboard.keys) do labels = labels .. (key.text and keyboard.usable[key] and key.text or "") end
		return labels
	end
	local before = usableKeys()
	press(keyboard, keysFor(id, "あ"))
	repeat keyboard:update(0) until keyboard.unchecked == ""
	keyboard:update(0)
	assert(keyboard.search, "the font lacks most kanji, so this takes a while")
	keyboard:_delete(true)
	typing.settle(keyboard)
	assert(usableKeys() == before, "the questions about a deleted kana go on")
	result = nil
	press(keyboard, keysFor(id, "あね"))
	typing.settle(keyboard)
	assert(keyboard.shown == "あね" and #keyboard.candidates == 0)
	for _, button in ipairs({ "a", "left", "right", "a" }) do typing.press(keyboard, button) end
	assert(result == nil and keyboard.text == "さくら" and keyboard.shown == "あね", "one press too many loses the text")
	local cursors = 0
	fake.onFillRoundRect = function() cursors = cursors + 1 end
	keyboard:draw()
	fake.onFillRoundRect = nil
	assert(cursors == 1, "the cursor still shows")
	typing.press(keyboard, "down")
	assert(keyboard.key.level == 0, "the bottom row is in reach")
	typing.press(keyboard, "b")
	assert(keyboard.typed ~= "" and keyboard.shown ~= "あね")

	for character in pairs(font.widths) do
		local codepoint = utf8.codepoint(character)
		if codepoint >= 0x3041 and codepoint < 0xFE00 and codepoint ~= 0x309B and codepoint ~= 0x309C then
			assert(typable[character] or character == "ー", id .. " cannot type " .. character)
		end
	end

	-- With the D-pad alone, every key and every candidate is in reach, on the longest list too.
	for _, reading in ipairs({ "", "こう", "はな", "さくら", "ひかり" }) do
		keyboard = open({})
		press(keyboard, keysFor(id, reading))
		typing.settle(keyboard)
		local reached = typing.places(keyboard)
		for _, key in ipairs(keyboard.keys) do assert(reached[key] or not keyboard.usable[key], reading .. " cannot reach " .. key.label) end
		for index, candidate in ipairs(keyboard.candidates) do assert(reached[index], reading .. " cannot reach " .. candidate) end
	end

	-- Kanji, katakana, hiragana, and other pages in one name
	keyboard = open({})
	typing.type(keyboard, keysFor(id, "はな"), "花")
	typing.type(keyboard, keysFor(id, "こ"), "子")
	assert(keyboard.text == "花子" and keyboard.typed == "")
	typing.type(keyboard, keysFor(id, "らーめん"), "ラーメン")
	typing.type(keyboard, keysFor(id, "がっこう"))
	typing.choose(keyboard, "123")
	typing.choose(keyboard, "7")
	typing.choose(keyboard, PdIme.methods[id].key)
	typing.type(keyboard, keysFor(id, "ぴょん"))
	typing.choose(keyboard, "空白")
	typing.type(keyboard, keysFor(id, "ね"))
	typing.choose(keyboard, "決定")
	assert(result == "花子ラーメンがっこう7ぴょん ね", "kana stay as they are: " .. tostring(result))

	-- B takes back whole kana, with their mark.
	keyboard = open({})
	press(keyboard, keysFor(id, "かが"))
	keyboard:_delete(true)
	assert(keyboard.typed == "か" and keyboard.candidates[2] == "カ")

	-- The length counts kana, not the keys on the way there.
	keyboard = open({ maxLength = 2 })
	press(keyboard, (id == "ja-kana" and "か゛か゛" or "gaga"))
	assert(keyboard.shown == "がが")
	typing.settle(keyboard)
	for _, key in ipairs(keyboard.keys) do assert(not (key.text and keyboard.usable[key]), "a full text takes no more, but " .. key.label .. " can be pressed") end
	keyboard = open({ text = "山田", maxLength = 2 })
	typing.settle(keyboard)
	for _, key in ipairs(keyboard.keys) do assert(not (key.text and keyboard.usable[key]), "nothing fits, but " .. key.label .. " can be pressed") end

	-- A reading may be longer than the text that is left. It is no text then, so it can only become a kanji.
	keyboard = open({ text = "山田太", maxLength = 4 })
	local function accepts()
		for _, key in ipairs(keyboard.keys) do if key.action == "accept" then return keyboard.usable[key] end end
	end
	typing.type(keyboard, keysFor(id, "ろ"))
	assert(accepts() and keyboard.candidates[1] == "ろ")
	typing.type(keyboard, keysFor(id, "う"))
	assert(not accepts() and keyboard.candidates[1] ~= "ろう", "ろう has no room")
	typing.choose(keyboard, "郎")
	assert(keyboard.text == "山田太郎" and accepts())
	keyboard = open({ text = "山田太", maxLength = 4 })
	typing.type(keyboard, keysFor(id, "ろう"))
	typing.choose(keyboard, "123")
	assert(keyboard.text == "山田太" and keyboard.typed == "", "what does not fit never gets into the text")
end

local keyboard = PdIme.new({ method = "ja-kana", onDone = function() end })
local function usable(label)
	for _, key in ipairs(keyboard.keys) do
		if key.label == label then return keyboard.usable[key] end
	end
end
assert(not usable("゛") and not usable("小"), "a mark needs a kana")
press(keyboard, "ま")
assert(not usable("゛") and not usable("゜") and not usable("小"), "ま has none of them")
press(keyboard, "は")
assert(usable("゛") and usable("゜") and not usable("小"))

-- Whatever letters give, the font can show it.
for letters, kana in pairs(romaji.kana) do
	for _, character in ipairs(characters(kana)) do assert(font.widths[character], letters .. " gives " .. character .. ", which the font lacks") end
end

-- Romaji as computers read it
local ROMAJI <const> = {
	honda = "ほんだ", honna = "ほんあ", honnna = "ほんな", hona = "ほな", honya = "ほにゃ", honnya = "ほんや", hon = "ほん", honn = "ほん",
	matcha = "まっちゃ", maccha = "まっちゃ", gakkou = "がっこう", issho = "いっしょ", shinjuku = "しんじゅく", tsuki = "つき", chikyuu = "ちきゅう", fujisan = "ふじさん",
	jennifa = "じぇんいふぁ", ["hanbaーgaー"] = "はんばーがー", ["nー"] = "んー", dhisuko = "でぃすこ", vaiorin = "ゔぁいおりん", xtu = "っ",
}
for letters, kana in pairs(ROMAJI) do
	keyboard = PdIme.new({ method = "ja-romaji", maxLength = 20, onDone = function() end })
	press(keyboard, letters)
	assert(keyboard.shown == kana, letters .. " is " .. keyboard.shown .. " instead of " .. kana)
	-- The keys left over look the same, so nothing jumps when the next one comes.
	assert(PdIme.methods["ja-romaji"].read(keyboard.typed) == kana)
end

-- Letters that are no kana yet cannot be accepted, and leave when the player goes on. There is room for shi where one kana fits.
local result
keyboard = PdIme.new({ method = "ja-romaji", maxLength = 2, onDone = function(text) result = text end })
press(keyboard, "sash")
assert(keyboard.shown == "さsh" and not usable("決定") and not usable("空白"))
assert(#keyboard.candidates == 0 and not usable("q") and not usable("a"), "only shi still fits")
press(keyboard, "i")
assert(keyboard.shown == "さし" and usable("決定"))
keyboard:_delete(true)
press(keyboard, "s")
typing.choose(keyboard, "123")
assert(keyboard.text == "さ" and keyboard.typed == "")
typing.choose(keyboard, "決定")
assert(result == "さ")

-- Kana that are longer than one place push the kanji along, and no row cuts them. The letter spacing of the game does not count.
playdate.graphics.setFontTracking(20)
keyboard = PdIme.new({ method = "ja-romaji", maxLength = 24, onDone = function() end })
press(keyboard, "hikari")
typing.settle(keyboard)
assert(playdate.graphics.getFontTracking() == 20)
playdate.graphics.setFontTracking(0)
assert(keyboard.long[1].span == 2 and keyboard.long[2].place == 2 and keyboard.firstPlace == 4 and keyboard.candidates[3] == "光")
keyboard.pick = 2
keyboard:_moveAcross(1)
assert(keyboard.candidates[keyboard.pick] == "光")
press(keyboard, "hikarihikarihikarihikari")
assert(keyboard.long[2].place == 10, "the katakana start their own row")
keyboard.pick = 1
keyboard:_moveDown(1)
assert(keyboard.pick == 2)
keyboard:_moveDown(-1)
assert(keyboard.pick == 1)
keyboard:_moveDown(1)
keyboard:_moveDown(1)
assert(keyboard.pick == nil, "below them are the keys")

-- Katakana that your own font lacks, or that make the text too long by your own rule, are not offered.
local own = fake.font("pd-ime/fonts/ja.fnt")
own.widths["ヒ"] = nil
for _, options in ipairs({ { font = own }, { maxLength = 3, measure = function(text) return utf8.len(text) + (text:find("ヒ", 1, true) and 1 or 0) end } }) do
	options.method, options.onDone = "ja-romaji", function() end
	keyboard = PdIme.new(options)
	press(keyboard, "hikari")
	typing.settle(keyboard)
	assert(keyboard.candidates[1] == "ひかり" and keyboard.candidates[2] == "光" and keyboard.firstPlace == 2)
end

-- Fonts with kana but no kanji, as in the SDK, draw a box for 小, 取消, and 英語. The small font says those.
for _, replacement in ipairs({ false, 13 }) do
	local kana = fake.font("pd-ime/fonts/ja.fnt")
	for character in pairs(kana.widths) do if utf8.codepoint(character) >= 0x3400 and utf8.codepoint(character) < 0xFE00 then kana.widths[character] = nil end end
	kana.widths[utf8.char(0xFFFD)] = replacement or nil
	for _, own in ipairs({ kana, fake.font("pd-ime/fonts/ja.fnt") }) do
		local said = own == kana and interface or own
		if said == own then for character, width in pairs(interface.widths) do own.widths[character] = width end end
		keyboard = PdIme.new({ font = own, method = "ja-kana", title = "なまえ", onDone = function() end })
		typing.settle(keyboard)
		press(keyboard, "は")
		typing.settle(keyboard)
		for _ = 1, 20 do keyboard:update(0) end
		local fontOf = {}
		fake.onDrawText = function(text, drawnWith) fontOf[text] = drawnWith end
		keyboard:draw()
		assert(fontOf["なまえ"] == own and fontOf["ま"] == own, "your font shows all it can")
		for _, word in ipairs({ "゛", "゜", "削除", "取消", "決定" }) do assert(fontOf[word] == said, word .. " cannot be read") end
		keyboard.list = 1
		keyboard:draw()
		fake.onDrawText = nil
		for _, word in ipairs({ "入力方法", "戻る", "英語" }) do assert(fontOf[word] == said, word .. " cannot be read") end
	end
	-- Even if the list opens before the font has been asked
	keyboard = PdIme.new({ font = kana, method = "ja-romaji", methods = { "ja-romaji", "en" }, onDone = function() end })
	keyboard.list = 1
	keyboard:draw()
	for _ = 1, 20 do keyboard:update(0) end
	local fontOfName
	fake.onDrawText = function(text, drawnWith) if text == "英語" then fontOfName = drawnWith end end
	keyboard:draw()
	fake.onDrawText = nil
	assert(fontOfName == interface, "the names follow in an open list")
end

-- With one place left, no key press asks the font about more than a few characters, whatever it lacks. A font without kanji gets no reading that is too long, and one with some kanji still does.
-- A character that the font lacks is compared twice.
local questions = 0
local collision = playdate.graphics.checkAlphaCollision
playdate.graphics.checkAlphaCollision = function(...)
	questions = questions + 0.5
	return collision(...)
end
for id, typed in pairs({ ["ja-kana"] = "し", ["ja-romaji"] = "si" }) do
	for _, some in ipairs({ "", "日真郎" }) do
		keyboard = PdIme.new({ font = fontWith(some), method = id, text = "あああ", maxLength = 4, onDone = function() end })
		for _ = 1, 30 do keyboard:update(0) end
		for _, character in ipairs(characters(typed)) do
			questions = 0
			press(keyboard, character)
			assert(questions <= 20, id .. ": " .. character .. " asks the font " .. questions .. " times")
			for _ = 1, 40 do
				questions = 0
				keyboard:update(0)
				assert(questions <= 20, "and then " .. questions .. " times in one frame")
			end
		end
		local goesOn = false
		for _, key in ipairs(keyboard.keys) do goesOn = goesOn or key.text ~= nil and key.text ~= "゛" and keyboard.usable[key] end
		assert(goesOn == (some ~= ""), id .. ": nothing longer without kanji")
		if goesOn then
			press(keyboard, id == "ja-kana" and "ん" or "n")
			typing.settle(keyboard)
			assert(keyboard.candidates[1] == "真", "しん becomes 真")
		end
	end
end
-- The same for a reading with many kanji, no longer reading, and a player who types faster than the font answers. The cursor waits on the last key until there is something to pick.
for id, typed in pairs({ ["ja-kana"] = "ちよ小う", ["ja-romaji"] = "chou" }) do
	keyboard = PdIme.new({ font = fontWith("日停"), method = id, text = "あああ", maxLength = 4, onDone = function() error("closed") end })
	for _ = 1, 30 do keyboard:update(0) end
	for _, character in ipairs(characters(typed)) do
		questions = 0
		press(keyboard, character)
		assert(questions <= 20, id .. ": " .. character .. " of ちょう asks the font " .. questions .. " times")
	end
	keyboard:_press()
	assert(keyboard.shown == "ちょう" and keyboard.text == "あああ", "nothing to pick yet")
	typing.settle(keyboard)
	assert(keyboard.candidates[keyboard.pick] == "停", "then the cursor is on the first kanji")
end
playdate.graphics.checkAlphaCollision = collision
