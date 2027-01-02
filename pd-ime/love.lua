-- Runs pd-ime in a game made with LÖVE 11, where players type with a gamepad. See docs/love.md.
-- It stands in for the parts of the Playdate SDK that the keyboard uses, and draws pixel for pixel what a Playdate shows.
local utf8 = require("utf8")

-- Wherever the game keeps this folder
local FOLDER = (...):gsub("%.", "/"):gsub("/?love$", "")
-- The keyboard counts frames of a Playdate, for example until a held button repeats.
local FRAME = 1 / 30
local BLACK, WHITE = { 0, 0, 0 }, { 1, 1, 1 }

---@param path string As the library writes it, such as pd-ime/fonts/ko
---@return string
local function locate(path) return (path:gsub("^pd%-ime", FOLDER)) end

---@param number number
---@return number
local function round(number) return math.floor(number + 0.5) end

local function fillRect(x, y, width, height) love.graphics.rectangle("fill", round(x), round(y), width, height) end

local function drawLine(x1, y1, x2, y2)
	x1, y1, x2, y2 = round(x1), round(y1), round(x2), round(y2)
	if y1 == y2 then
		fillRect(x1, y1, x2 - x1 + 1, 1)
		return
	end
	-- Only the check mark is slanted, at 45 degrees. A Playdate also fills the corner above each step.
	local down = y2 > y1
	for step = 0, x2 - x1 - 1 do fillRect(x1 + step, down and y1 + step or y1 - step - 1, 2, 1) end
	fillRect(down and x2 or x1, math.max(y1, y2), 1, 1)
end

local function fillRoundRect(x, y, width, height)
	fillRect(x + 1, y, width - 2, height)
	fillRect(x, y + 1, width, height - 2)
end

-- By radius, the first and the last pixel of each row of a corner below the edge
local CORNERS = { [2] = { { 0, 1 } }, [4] = { { 1, 3 }, { 1, 1 }, { 0, 1 } } }

local function drawRoundRect(x, y, width, height, radius)
	local corner = CORNERS[radius]
	local right, bottom, below = x + width - 1, y + height - 1, #corner + 1
	for _, edgeY in ipairs({ y, bottom }) do fillRect(x + radius - 1, edgeY, width - 2 * radius + 2, 1) end
	for row, ends in ipairs(corner) do
		local length = ends[2] - ends[1] + 1
		for _, rowY in ipairs({ y + row, bottom - row }) do
			fillRect(x + ends[1], rowY, length, 1)
			fillRect(right - ends[2], rowY, length, 1)
		end
	end
	for _, edgeX in ipairs({ x, right }) do fillRect(edgeX, y + below, 1, height - 2 * below) end
end

-- A font of this library: its picture has the characters of the .fnt file in the same order, each in a cell of this size.
local CELL_WIDTH, CELL_HEIGHT = 12, 14

-- Gives the black letters of the picture the current color.
local inCurrentColor

local Font = {}
Font.__index = Font

---@param path string
local function newFont(path)
	path = locate(path)
	if not love.filesystem.getInfo(path .. ".fnt") then return nil end
	inCurrentColor = inCurrentColor or love.graphics.newShader("vec4 effect(vec4 color, Image letters, vec2 place, vec2 _) { return vec4(color.rgb, color.a * Texel(letters, place).a); }")
	local image = love.graphics.newImage(path .. "-table-" .. CELL_WIDTH .. "-" .. CELL_HEIGHT .. ".png")
	image:setFilter("nearest", "nearest")
	local font = { image = image, cell = love.graphics.newQuad(0, 0, CELL_WIDTH, CELL_HEIGHT, image:getDimensions()), places = {}, widths = {} }
	local place = 0
	for line in love.filesystem.lines(path .. ".fnt") do
		local character, width = line:match("^(%S+)%s+(%d+)%s*$")
		if character then
			if character == "space" then character = " " end
			font.places[character], font.widths[character] = place, tonumber(width)
			place = place + 1
		end
	end
	return setmetatable(font, Font)
end

function Font:getHeight() return CELL_HEIGHT end

function Font:getTextWidth(text)
	local width = 0
	for character in text:gmatch(utf8.charpattern) do width = width + (self.widths[character] or 0) end
	return width
end

function Font:drawText(text, x, y)
	x, y = round(x), round(y)
	local columns, shader = self.image:getWidth() / CELL_WIDTH, love.graphics.getShader()
	love.graphics.setShader(inCurrentColor)
	for character in text:gmatch(utf8.charpattern) do
		local place = self.places[character]
		if place then
			self.cell:setViewport(place % columns * CELL_WIDTH, math.floor(place / columns) * CELL_HEIGHT, CELL_WIDTH, CELL_HEIGHT)
			love.graphics.draw(self.image, self.cell, x, y)
			x = x + self.widths[character]
		end
	end
	love.graphics.setShader(shader)
end

---The game's own font. The keyboard knows a missing character by its width of 0, as long as U+FFFD has none either.
---@param font love.Font
local function wrapFont(font)
	local function known(text)
		return (text:gsub(utf8.charpattern, function(character)
			if character == utf8.char(0xFFFD) or not font:hasGlyphs(character) then return "" end
		end))
	end
	return {
		getHeight = function() return font:getHeight() end,
		getTextWidth = function(_, text) return font:getWidth(known(text)) end,
		drawText = function(_, text, x, y)
			love.graphics.setFont(font)
			love.graphics.print(known(text), round(x), round(y))
		end,
	}
end

-- All that the keyboard draws in the font of the system is this sign for the B button.
local buttonSign = {
	getHeight = function() return 20 end,
	getTextWidth = function() return 18 end,
	drawText = function(_, _, x, y)
		for row = 0, 17 do
			local half = round(math.sqrt(81 - (row - 8.5) ^ 2))
			fillRect(x + 9 - half, y + row, 2 * half, 1)
		end
		love.graphics.setColor(WHITE)
		fillRect(x + 6, y + 4, 6, 10)
		fillRect(x + 12, y + 5, 1, 3)
		fillRect(x + 12, y + 9, 1, 4)
		love.graphics.setColor(BLACK)
		fillRect(x + 8, y + 6, 3, 2)
		fillRect(x + 8, y + 10, 3, 2)
	end,
}

-- Nothing but the keyboard draws on its canvas, so there is nothing to put back.
local function nothing() end

-- Each button of a gamepad, and the key that does the same
local KEYS = { a = "return", b = "backspace", dpup = "up", dpdown = "down", dpleft = "left", dpright = "right" }
local held, pressed = {}, {}

---LÖVE may run several frames for one of the keyboard's, so a press counts until the keyboard has seen it.
local function readButtons()
	for button, key in pairs(KEYS) do
		local down = love.keyboard.isDown(key)
		for _, joystick in ipairs(love.joystick.getJoysticks()) do down = down or joystick:isGamepadDown(button) end
		if down and not held[button] then pressed[button] = true end
		held[button] = down
	end
end

-- What the library's files see as global
local library = setmetatable({
	utf8 = utf8,
	playdate = {
		kButtonA = "a",
		kButtonB = "b",
		kButtonUp = "dpup",
		kButtonDown = "dpdown",
		kButtonLeft = "dpleft",
		kButtonRight = "dpright",
		buttonJustPressed = function(button) return pressed[button] end,
		buttonIsPressed = function(button) return held[button] end,
		graphics = {
			kColorBlack = BLACK,
			kColorWhite = WHITE,
			setColor = love.graphics.setColor,
			-- Text has the color of everything else here, so inverted text is white.
			kDrawModeCopy = BLACK,
			kDrawModeInverted = WHITE,
			setImageDrawMode = love.graphics.setColor,
			clear = love.graphics.clear,
			fillRect = fillRect,
			fillRoundRect = fillRoundRect,
			drawRoundRect = drawRoundRect,
			drawLine = drawLine,
			setClipRect = love.graphics.setScissor,
			clearClipRect = love.graphics.setScissor,
			pushContext = function() love.graphics.push("all") end,
			popContext = love.graphics.pop,
			font = { new = newFont },
			getSystemFont = function() return buttonSign end,
			clearStencil = nothing,
			setDrawOffset = nothing,
			setLineWidth = nothing,
			setStrokeLocation = nothing,
			getFontTracking = nothing,
			setFontTracking = nothing,
		},
	},
}, { __index = _G })

local imported = {}
---Like Playdate's import: a file runs once, and what it returns comes only from that run.
---@param path string
function library.import(path)
	-- Fonts are found by their path. Importing their picture only packs them on the Playdate.
	if imported[path] or path:find("^CoreLibs/") or path:find("%.png$") then return end
	imported[path] = true
	local file = locate(path) .. ".lua"
	-- LuaJIT does not know <const>.
	local source = assert(love.filesystem.read(file)):gsub(" <const>", "")
	return setfenv(assert(loadstring(source, "@" .. file)), library)()
end

library.import("pd-ime/keyboard")
local PdIme = library.PdIme
local newKeyboard, update, draw = PdIme.new, PdIme.update, PdIme.draw

---Adds an input method, in the order of the list that players see. Its font needs no import.
---@param id string Such as ko-2set
function PdIme.import(id) library.import("pd-ime/" .. id) end

---@return number scale The largest whole number at which 400 by 240 pixels still fit into the window
---@return number width Of the window at that scale
---@return number height
local function measureWindow()
	local width, height = love.graphics.getPixelDimensions()
	local scale = math.max(1, math.floor(math.min(width / 400, height / 240)))
	return scale, math.max(400, math.ceil(width / scale)), math.max(240, math.ceil(height / scale))
end

---@param self PdIme
local function setCanvas(self)
	self.canvas = love.graphics.newCanvas(self.config.width or 400, self.config.height or 240, { dpiscale = 1 })
	self.canvas:setFilter("nearest", "nearest")
end

---Follows the window. The cursor and what is typed stay as they are.
---@param self PdIme
local function fitWindow(self)
	local scale, width, height = measureWindow()
	self.scale = scale
	if width == self.config.width and height == self.config.height then return end
	self.config.width, self.config.height = width, height
	setCanvas(self)
	local key, pick = self.key, self.pick
	self.layout = newKeyboard(self.config).layout
	self:_use(self.method, self.page)
	for _, other in ipairs(self.keys) do
		if other.level == key.level and other.label == key.label then self.key = other end
	end
	while self.unchecked ~= "" do self:_check() end
	self.pick = pick
end

---@param config PdImeConfig Its font is one of LÖVE's. Without width and height, the keyboard fills the window and follows its size.
---@return PdIme
function PdIme.new(config)
	-- The button that opens the keyboard is still down, and is no press for it.
	readButtons()
	pressed = {}
	local scale, width, height
	if not (config.width or config.height) then scale, width, height = measureWindow() end
	config = setmetatable({ font = config.font and wrapFont(config.font), width = width, height = height }, { __index = config })
	local self = newKeyboard(config)
	self.config, self.scale, self.clock = config, scale, FRAME
	setCanvas(self)
	return self
end

---@param dt number Seconds since the last call, from love.update
function PdIme:update(dt)
	if self.scale then fitWindow(self) end
	readButtons()
	self.clock = self.clock + dt
	if self.clock < FRAME then return end
	self.clock = self.clock % FRAME
	update(self, 0)
	pressed = {}
end

function PdIme:draw()
	love.graphics.push("all")
	love.graphics.reset()
	love.graphics.setCanvas(self.canvas)
	draw(self)
	love.graphics.pop()
	love.graphics.push("all")
	love.graphics.setColor(WHITE)
	if self.scale then
		love.graphics.origin()
		love.graphics.scale(self.scale / love.graphics.getDPIScale())
	end
	love.graphics.draw(self.canvas)
	love.graphics.pop()
end

return PdIme
