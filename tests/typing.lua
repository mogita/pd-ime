---Types on a keyboard as a player does, with button presses only.
local fake = ...
local typing = {}

local DIRECTIONS <const> = { "up", "down", "left", "right" }

---Waits until the font has been asked about everything on the screen.
function typing.settle(keyboard)
	repeat keyboard:update(0) until #keyboard.unsure == 0 and keyboard.checked == #keyboard.offered
end

function typing.press(keyboard, button)
	fake.pressed, fake.held = button, button
	keyboard:update(0)
	fake.pressed, fake.held = nil, nil
	typing.settle(keyboard)
end

---Every place the D-pad can take the cursor, with the shortest way there
function typing.places(keyboard)
	local start = keyboard.pick or keyboard.key
	local found, queue = { [start] = {} }, { start }
	for _, place in ipairs(queue) do
		for _, button in ipairs(DIRECTIONS) do
			if type(place) == "number" then keyboard.pick = place else keyboard.pick, keyboard.key = nil, place end
			typing.press(keyboard, button)
			local next = keyboard.pick or keyboard.key
			if not found[next] then
				found[next] = { table.unpack(found[place]) }
				table.insert(found[next], button)
				table.insert(queue, next)
			end
		end
	end
	if type(start) == "number" then keyboard.pick = start else keyboard.pick, keyboard.key = nil, start end
	return found
end

---Goes to a key or a character with the D-pad and presses A.
---@return number presses
function typing.choose(keyboard, wanted)
	for place, way in pairs(typing.places(keyboard)) do
		local label = type(place) == "number" and keyboard.candidates[place] or place.label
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

return typing
