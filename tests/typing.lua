---Types on a keyboard as a player does, with button presses only.
local fake = ...
local typing = {}

local DIRECTIONS <const> = { "up", "down", "left", "right" }

---Waits until the font has been asked about everything on the screen.
function typing.settle(keyboard)
	repeat keyboard:update(0) until #keyboard.unsure == 0 and keyboard.unchecked == "" and not keyboard.search
end

function typing.press(keyboard, button)
	fake.pressed, fake.held = button, button
	keyboard:update(0)
	fake.pressed, fake.held = nil, nil
	typing.settle(keyboard)
end

---Every place the D-pad can take the cursor, with the shortest way there; "text" is one of them.
function typing.places(keyboard)
	local start, key = keyboard.pick or keyboard.key, keyboard.key
	local below
	local function go(place)
		keyboard.inText, keyboard.pick = place == "text", type(place) == "number" and place or nil
		if type(place) == "table" then keyboard.key = place elseif place == "text" then keyboard.key = below end
	end
	local found, queue = { [start] = {} }, { start }
	for _, place in ipairs(queue) do
		for _, button in ipairs(place == "text" and { "up", "down" } or DIRECTIONS) do
			go(place)
			typing.press(keyboard, button)
			local next = keyboard.inText and "text" or keyboard.pick or keyboard.key
			if not found[next] then
				found[next] = { table.unpack(found[place]) }
				table.insert(found[next], button)
				if next == "text" then below = keyboard.key end
				table.insert(queue, next)
			end
		end
	end
	go(start)
	keyboard.key = key
	return found
end

---Goes to a key or a character with the D-pad and presses A.
---@return number presses
function typing.choose(keyboard, wanted)
	for place, way in pairs(typing.places(keyboard)) do
		local label = type(place) == "number" and keyboard.candidates[place] or type(place) == "table" and place.label
		if label == wanted then
			for _, button in ipairs(way) do typing.press(keyboard, button) end
			typing.press(keyboard, "a")
			return #way + 1
		end
	end
	error("cannot reach " .. wanted, 2)
end

---Types keys one after another, then picks a character if one is wanted.
---@return number presses
function typing.type(keyboard, keys, character)
	local presses = 0
	for _, codepoint in utf8.codes(keys) do presses = presses + typing.choose(keyboard, utf8.char(codepoint)) end
	return presses + (character and typing.choose(keyboard, character) or 0)
end

---Proves that every character of the font can be typed, for a method that looks characters up in a table.
---@param id string
---@param path string The table
function typing.proveTable(id, path)
	local words = dofile(path).characters
	local font = playdate.graphics.font.new("pd-ime/fonts/" .. PdIme.methods[id].font)
	local typable, prefixes, following = {}, { [""] = true }, {}
	for syllable, characters in pairs(words) do
		assert(utf8.len(syllable) <= 6, "a long syllable: " .. syllable)
		local shows = false
		for _, codepoint in utf8.codes(characters) do
			local character = utf8.char(codepoint)
			-- Unicode has some characters a second time for old encodings. They look the same, but names with them are not equal.
			assert(codepoint < 0xF900 or codepoint > 0xFAFF, syllable .. " offers a second " .. character)
			typable[character] = true
			shows = shows or font.widths[character] ~= nil
		end
		-- The start of a syllable leads on only if the font has a character at the end.
		local start = ""
		for _, codepoint in utf8.codes(shows and syllable or "") do
			following[start] = following[start] or {}
			following[start][utf8.char(codepoint)] = true
			start = start .. utf8.char(codepoint)
			prefixes[start] = true
		end
	end
	for character in pairs(font.widths) do
		if utf8.codepoint(character) >= 0x3400 and utf8.codepoint(character) < 0xFE00 then
			assert(typable[character], "the font has a character that cannot be typed: " .. character)
		end
	end

	-- After any start of a syllable, the D-pad alone reaches every letter that can follow and every character on offer. Together they are every character of the font.
	local keyboard = PdIme.new({ method = id, onDone = function() end })
	local offered = {}
	for prefix in pairs(prefixes) do
		keyboard.typed = prefix
		keyboard:_refresh()
		typing.settle(keyboard)
		local reached, letters = typing.places(keyboard), {}
		for key in pairs(reached) do
			if type(key) == "table" and key.text then
				assert(prefixes[prefix .. key.text], prefix .. " cannot go on to " .. key.text)
				letters[key.text] = true
			end
		end
		-- Asks the table, not the keys, so a letter without a key is noticed.
		for letter in pairs(following[prefix] or {}) do assert(letters[letter], prefix .. " does not lead to " .. letter) end
		for index, character in ipairs(keyboard.candidates) do
			assert(reached[index], prefix .. " cannot reach " .. character)
			assert(font.widths[character], "the font cannot show " .. character)
			offered[character] = true
		end
	end
	for character in pairs(typable) do assert(offered[character] or not font.widths[character], character .. " is never offered") end
end

return typing
