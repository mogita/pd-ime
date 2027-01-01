---A stand-in for the parts of the Playdate SDK that pd-ime uses, so tests run with plain Lua. Fonts measure like the real ones, from their .fnt files.
local fake = { pressed = nil, held = nil }

local REPLACEMENT <const> = utf8.char(0xFFFD)

---@param path string
function fake.font(path)
	local widths = {}
	for line in io.lines(path) do
		local character, width = line:match("^(%S+)%s+(%d+)%s*$")
		if character then widths[character == "space" and " " or character] = tonumber(width) end
	end
	local font = { widths = widths }
	function font:getTextWidth(text)
		local width = 0
		for _, codepoint in utf8.codes(text) do width = width + (widths[utf8.char(codepoint)] or widths[REPLACEMENT] or 0) end
		-- The letter spacing of the game counts between characters, in every font.
		return width + math.max(0, utf8.len(text) - 1) * tonumber(fake.state.tracking or 0)
	end
	function font:getHeight() return 14 end
	-- A picture remembers what was drawn on it.
	function font:drawText(text, x, y)
		if fake.onDrawText and not fake.picture then fake.onDrawText(text, font, x, y) end
		if fake.picture then fake.picture.drawn = widths[text] and text or widths[REPLACEMENT] and REPLACEMENT or "" end
	end
	return font
end

local function nothing() end

-- What a game can leave behind for the next drawing. A pushed context starts from the same values, and popping brings the old ones back.
fake.state = {}
local states = {}
local function set(name)
	return function(...) fake.state[name] = table.concat({ ... }, " ") end
end
local graphics = setmetatable({
	setDrawOffset = set("offset"),
	setClipRect = set("clip"),
	clearClipRect = function() fake.state.clip = nil end,
	setStencilPattern = set("stencil"),
	clearStencil = function() fake.state.stencil = nil end,
	setLineWidth = set("lineWidth"),
	setStrokeLocation = set("stroke"),
	setImageDrawMode = set("mode"),
	setColor = set("color"),
	setFontTracking = set("tracking"),
	getFontTracking = function() return tonumber(fake.state.tracking or 0) end,
	kDrawModeCopy = "copy",
	kDrawModeInverted = "inverted",
	kDrawModeFillBlack = "black",
	kDrawModeFillWhite = "white",
	kColorBlack = "black",
	kColorWhite = "white",
	kStrokeCentered = "centered",
	kStrokeOutside = "outside",
	drawLine = function(...)
		fake.lines = (fake.lines or 0) + 1
		if fake.onDrawLine then fake.onDrawLine(...) end
	end,
	fillRoundRect = function(...) if fake.onFillRoundRect then fake.onFillRoundRect(...) end end,
	fillRect = function(...) if fake.onFillRect then fake.onFillRect(...) end end,
	image = {
		new = function() return { clear = function() end, setMaskImage = function(self, mask) self.drawn = mask.drawn end } end,
	},
	pushContext = function(picture)
		table.insert(states, fake.state)
		local copy = {}
		for name, value in pairs(fake.state) do copy[name] = value end
		fake.picture, fake.state = picture, copy
	end,
	popContext = function() fake.picture, fake.state = nil, table.remove(states) end,
	-- Ink against the rest of another character: they touch unless both are the same.
	checkAlphaCollision = function(one, _, _, _, other) return one.drawn ~= other.drawn end,
	font = { new = function(path) return fake.fonts[path] end },
	getSystemFont = function() return fake.font("pd-ime/fonts/ko.fnt") end,
}, { __index = function() return nothing end })

fake.fonts = {}
playdate = {
	graphics = graphics,
	kButtonA = "a",
	kButtonB = "b",
	kButtonUp = "up",
	kButtonDown = "down",
	kButtonLeft = "left",
	kButtonRight = "right",
	buttonJustPressed = function(button) return fake.pressed == button end,
	buttonIsPressed = function(button) return fake.held == button end,
	getCrankChange = function() return 0 end,
}

local imported = {}
---Like Playdate's import: a file runs once, and what it returns comes only from that run.
function import(path)
	if path:find("^CoreLibs/") or path:find("%.png$") or imported[path] then return end
	imported[path] = true
	return dofile(path .. ".lua")
end

return fake
