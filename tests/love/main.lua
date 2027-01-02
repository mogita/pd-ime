-- tests/love.sh puts the example from docs/love.md next to this file as game.lua, in a game that has nothing else but pd-ime. This plays it with a gamepad.
local PdIme = require("pd-ime.love")

-- What the Simulator draws (SDK 3.1.2): frames, a cursor with a letter, the check mark, lines and text between two pixels, and the sign for B
local SHAPES = [[
...########......#########....#########.......................
.###......###...##.......##..###########.........######.......
.#..........#...#.........#..###########.......##########.....
##..........##..#.........#..###########......############....
#............#..#.........#..####...####.....##############...
#............#..#.........#..#######.###....#####......#####..
#............#..#.........#..####....###....#####.......####..
##..........##..#.........#..###.###.###...######..###..#####.
.#..........#...#.........#..###.###.###...######..###..#####.
.###......###...##.......##..####....###...######......######.
...########......#########....#########....######.......#####.
................................#..........######..###..#####.
.........##.....................#..........######..###..#####.
........###.....##..########...#.#..........#####.......####..
.......###......##.............#.#....####..#####......#####..
.##...###..........########...#...#..#...#...##############...
.###.###......................#####..#...#....############....
..#####.......................#...#..#...#.....##########.....
...###.......................#.....#.#...#.......######.......
....#........................#.....#..####....................
]]

local function shapes()
	local gfx = getfenv(PdIme.addMethod).playdate.graphics
	local font, canvas = gfx.font.new("pd-ime/fonts/interface"), love.graphics.newCanvas(62, 20, { dpiscale = 1 })
	love.graphics.setCanvas(canvas)
	gfx.clear(gfx.kColorWhite)
	gfx.setColor(gfx.kColorBlack)
	gfx.drawRoundRect(0, 0, 14, 11, 4)
	gfx.drawRoundRect(15.5, 0, 11, 11, 2)
	gfx.fillRoundRect(28.5, 0, 11, 11, 2)
	gfx.setImageDrawMode(gfx.kDrawModeInverted)
	font:drawText("a", 31.5, -1)
	gfx.setImageDrawMode(gfx.kDrawModeCopy)
	for line = 0, 1 do
		gfx.drawLine(1, 15 + line, 4, 18 + line)
		gfx.drawLine(4, 18 + line, 10, 12 + line)
	end
	gfx.fillRect(15.5, 13, 2, 2)
	gfx.drawLine(19.5, 13, 26.5, 13)
	gfx.drawLine(19.25, 15, 26.25, 15)
	font:drawText("Ag", 28.5, 9)
	gfx.getSystemFont():drawText("Ⓑ", 43, 1)
	love.graphics.setCanvas()
	local pixels, rows = canvas:newImageData(), ""
	for y = 0, 19 do
		for x = 0, 61 do rows = rows .. (pixels:getPixel(x, y) < 0.5 and "#" or ".") end
		rows = rows .. "\n"
	end
	return rows
end

local held
love.joystick.getJoysticks = function() return { { isGamepadDown = function(_, button) return button == held end } } end
love.keyboard.isDown = function() return false end

-- The keyboard that is open, and the name that the game draws without one
local keyboard, name
local new, drawText = PdIme.new, PdIme.drawText
PdIme.new = function(config)
	keyboard = new(config)
	return keyboard
end
PdIme.drawText = function(text, ...)
	name = text
	return drawText(text, ...)
end

---@param count number Of a screen with 60 per second
local function frames(count)
	for _ = 1, count do
		love.update(1 / 60)
		love.graphics.origin()
		love.draw()
	end
end

local function tap(button)
	held = button
	love.gamepadpressed(nil, button)
	frames(4)
	held = nil
	frames(4)
end

---Puts the cursor on a key, without walking there, and presses A.
local function press(label)
	for _, key in ipairs(keyboard.keys) do
		if key.label == label and keyboard.usable[key] then
			keyboard.key, keyboard.pick = key, nil
			tap("a")
			return
		end
	end
	error("no key to press: " .. label)
end

local function pick(character)
	frames(40)
	for index, candidate in ipairs(keyboard.candidates) do
		if candidate == character then
			keyboard.pick = index
			tap("a")
			return
		end
	end
	error("not offered: " .. character)
end

local function equal(what, actual, expected) assert(actual == expected, what .. " is " .. tostring(actual) .. " and not " .. tostring(expected)) end

local function test()
	local drawn = shapes()
	assert(drawn == SHAPES, "the shapes differ from a Playdate's:\n" .. drawn)

	love.filesystem.load("game.lua")()
	frames(1)
	equal("the first name", name, "")

	-- The press that opens the keyboard types nothing, however long it lasts.
	held = "a"
	love.gamepadpressed(nil, "a")
	frames(60)
	held = nil
	equal("the text after opening", keyboard.text .. keyboard.typed, "")
	local first = keyboard.key
	tap("dpleft")
	assert(keyboard.key.x < first.x, "the D-pad does not move the cursor")

	for letter in ("long"):gmatch(".") do press(letter) end
	pick("龙")
	press("拼音")
	equal("the list", #keyboard.methods, 2)
	tap("dpdown")
	tap("a")
	for _, key in ipairs({ "ㅎ", "ㅏ", "ㄴ" }) do press(key) end
	-- The keyboard has one frame for two of the screen. A press in either of them counts, and only once.
	for wait = 1, 2 do
		frames(wait)
		held = "b"
		frames(1)
		held = nil
		frames(4)
		equal("the text after deleting", keyboard.text .. keyboard.shown, "龙하")
		press("ㄴ")
	end

	-- A larger window gives wider keys and more rows. Everything typed stays, and so does the cursor.
	press("한글")
	tap("dpup")
	tap("a")
	for letter in ("ji"):gmatch(".") do press(letter) end
	frames(40)
	keyboard.pick = 15
	local open, cell, rows, candidate = keyboard, keyboard.layout.cell, keyboard.candidateRows, keyboard.candidates[15]
	love.window.setMode(1000, 600)
	frames(1)
	assert(keyboard == open and keyboard.layout.cell > cell and keyboard.candidateRows > rows, "the keyboard does not grow with the window")
	equal("the picked character", keyboard.candidates[keyboard.pick], candidate)
	equal("the text", keyboard.text .. keyboard.shown, "龙한ji")
	love.window.setMode(300, 200)
	frames(1)
	keyboard.pick = nil
	for _ = 1, 2 do tap("b") end

	press("确定")
	equal("the name", name, "龙한")
	tap("a")
	assert(keyboard.text == "龙한", "the keyboard opens again with the name")
	press("取消")
	equal("the name after canceling", name, "龙한")

	-- The game's own font. What it lacks is not offered.
	PdIme.import("en")
	keyboard = PdIme.new({ font = love.graphics.newFont(14), width = 400, height = 240, onDone = function() end })
	for _ = 1, 40 do keyboard:update(1 / 60) end
	keyboard:draw()
	equal("the only language", keyboard.method.id .. #keyboard.methods, "en1")

	-- Held for a second, B deletes as much as on a Playdate.
	keyboard = PdIme.new({ text = "abcdefghijkl", onDone = function() end })
	held = "b"
	for _ = 1, 60 do keyboard:update(1 / 60) end
	held = nil
	equal("what is left", keyboard.text, "abcd")

	assert(_G.PdIme == nil and _G.playdate == nil and _G.import == nil, "something became global")
	equal("the version in another folder", require("libs.pd-ime.love").version, "in libs")
end

function love.load()
	local passed, message = xpcall(test, debug.traceback)
	print(passed and "ok love" or message)
	love.event.quit(passed and 0 or 1)
end
