import "CoreLibs/graphics"

local gfx <const> = playdate.graphics

local GRID_X <const>, COLUMNS <const>, CELL_WIDTH <const>, ROW_HEIGHT <const> = 20, 10, 36, 26
local TEXT_Y <const>, TEXT_WIDTH <const> = 36, 310
local CANDIDATE_Y <const> = 64
local ACTION_Y <const> = 202
-- What a cursor covers; shorter fonts sit in the middle of it.
local LINE_HEIGHT <const> = 22
local REPEAT_DELAY <const>, REPEAT_INTERVAL <const> = 10, 3
local CRANK_STEP <const> = 24
-- Asking a font for a character is slow on the device, so keys and characters are checked a few per frame.
local CHECKS_PER_FRAME <const> = 10

-- * and _ are left out, because playdate.graphics.drawText takes them as bold and italics.
local LATIN_PAGES <const> = {
	lower = { "qwertyuiop", "asdfghjkl", "zxcvbnm" },
	upper = { "QWERTYUIOP", "ASDFGHJKL", "ZXCVBNM" },
	digits = { "1234567890", "-'.,!?&+/:", "()~=#@%" },
}

---What a language file sets up. See AGENTS.md for how to add one.
---@class PdImeLanguage
---@field id string Name of its font in pd-ime/fonts/
---@field sample string One character of the language, for its width
---@field rows string[] Keys of the language's page; a space leaves a gap. More than 10 in a row get narrower.
---@field labels {page: string, space: string, cancel: string, accept: string, delete: string, hint: string?}
---@field direct boolean? What is being typed is text already, so there is nothing to pick
---@field read fun(typed: string): shown: string, done: string?, rest: string? How the keys typed so far look. Text that later keys cannot change any more goes into done, and the keys left over into rest.
---@field leadsTo (fun(typed: string, shows: fun(character: string): boolean): string?)? The first character that these keys can still become and that shows, or nil at a dead end. Goes together with offer.
---@field offer (fun(typed: string): string)? The characters to pick from as one text, common ones first. The keyboard leaves out what the font lacks.

---@class PdImeKey
---@field level number Rows above the bottom row
---@field x number
---@field width number
---@field label string
---@field textX number
---@field text string? What the key types
---@field page string?
---@field action "space"|"cancel"|"accept"?

---@class PdImeConfig
---@field language PdImeLanguage
---@field onDone fun(text: string?) No text when the player cancels
---@field font any? Your own font, in place of the language's default font
---@field title string?
---@field text string? Text to start from
---@field limit number? Longest text; what fits on the line without this
---@field measure (fun(text: string): number)? How text counts towards the limit; characters without this
---@field labels table? Your own labels, in place of the language's
---@field drawFrame fun(title: string, backLabel: string)? Draws everything around the keyboard, in place of the default frame

---@class PdIme
---@field text string What has been typed so far
---@field typed string Keys of the unfinished character
---@field shown string How the unfinished character looks
---@field candidates string[] Characters to pick from
---@field unchecked string Characters on offer that the font has not been asked about yet
---@field pick number? Selected candidate; nil while a key is selected
---@field key PdImeKey
---@field usable table<PdImeKey, boolean>
---@field unsure PdImeKey[] Keys that count as usable until the font has been asked about them
---@field page "language"|"lower"|"upper"|"digits"
PdIme = {}
PdIme.__index = PdIme

---Measured keys and font checks of the keyboard opened last, for the next one with the same font, language, and labels
local latest = {}

---Tells which characters a font has. Playdate draws U+FFFD in place of a missing one, or nothing if the font lacks that too, and getGlyph crashes the Simulator.
---@return fun(character: string): boolean
local function newFontCheck(font)
	local known = {}
	local replacement <const> = utf8.char(0xFFFD)
	local width <const>, height <const> = font:getTextWidth(replacement), font:getHeight()
	local function inkOf(character, ink)
		ink:clear(gfx.kColorClear)
		gfx.pushContext(ink)
		gfx.setImageDrawMode(gfx.kDrawModeCopy)
		font:drawText(character, 0, 0)
		gfx.popContext()
		return ink
	end
	-- Solid wherever the character has no ink
	local function restOf(character)
		local rest, mask = gfx.image.new(width, height, gfx.kColorBlack), gfx.image.new(width, height, gfx.kColorWhite)
		gfx.pushContext(mask)
		gfx.setImageDrawMode(gfx.kDrawModeFillBlack)
		font:drawText(character, 0, 0)
		gfx.popContext()
		rest:setMaskImage(mask)
		return rest
	end
	local function touch(one, other)
		return gfx.checkAlphaCollision(one, 0, 0, gfx.kImageUnflipped, other, 0, 0, gfx.kImageUnflipped)
	end
	local ink, replacementInk, replacementRest
	return function(character)
		if known[character] == nil then
			local characterWidth = font:getTextWidth(character)
			if characterWidth == 0 or characterWidth ~= width then
				known[character] = characterWidth > 0
			else
				if not ink then
					ink, replacementInk = gfx.image.new(width, height), inkOf(replacement, gfx.image.new(width, height))
					replacementRest = restOf(replacement)
				end
				known[character] = touch(inkOf(character, ink), replacementRest) or touch(restOf(character), replacementInk)
			end
		end
		return known[character]
	end
end

local function addKey(cache, keys, key)
	key.textX = key.x + math.floor((key.width - cache.font:getTextWidth(key.label)) / 2)
	table.insert(keys, key)
end

---Each page is measured when it first shows, because all of them at once take too long for one frame.
---@param cache table
---@param page string
---@return PdImeKey[]
local function keysOf(cache, page)
	if cache.pages[page] then return cache.pages[page] end
	if not cache.actions then
		cache.actions = {}
		local labels = cache.labels
		local actions = {
			{ page = "language", label = labels.page },
			{ page = "lower", label = "abc" },
			{ page = "upper", label = "ABC" },
			{ page = "digits", label = "123" },
			{ action = "space", label = labels.space },
			{ action = "cancel", label = labels.cancel },
			{ action = "accept", label = labels.accept },
		}
		for index, key in ipairs(actions) do
			key.level, key.width = 0, 51
			key.x = GRID_X + 1 + (index - 1) * key.width
			addKey(cache, cache.actions, key)
		end
	end
	local rows, keys = LATIN_PAGES[page] or cache.language.rows, {}
	for row, letters in ipairs(rows) do
		local count = utf8.len(letters)
		local width = math.min(CELL_WIDTH, math.floor(COLUMNS * CELL_WIDTH / count))
		local x = GRID_X + (COLUMNS * CELL_WIDTH - count * width) / 2
		for _, codepoint in utf8.codes(letters) do
			local letter = utf8.char(codepoint)
			if letter ~= " " then
				addKey(cache, keys, { level = #rows + 1 - row, x = x, width = width, label = letter, text = letter })
			end
			x = x + width
		end
	end
	for _, key in ipairs(cache.actions) do table.insert(keys, key) end
	keys.levels = #rows
	cache.pages[page] = keys
	return keys
end

---Give a language its three answers from a table that write_table in tools/sources.py makes.
---@param language PdImeLanguage
---@param words {characters: table<string, string>, next: table<string, string>} The characters each syllable stands for, common ones first, and the keys that can follow the start of a syllable
function PdIme.useTable(language, words)
	function language.read(typed) return typed end

	function language.offer(typed) return words.characters[typed] or "" end

	function language.leadsTo(typed, shows)
		local characters, next = words.characters[typed], words.next[typed]
		if characters then
			for _, codepoint in utf8.codes(characters) do
				local character = utf8.char(codepoint)
				if shows(character) then return character end
			end
		end
		if next then
			for _, codepoint in utf8.codes(next) do
				local character = language.leadsTo(typed .. utf8.char(codepoint), shows)
				if character then return character end
			end
		end
	end
end

-- Languages with the same characters share a font.
local defaultFonts = {}

---@param language PdImeLanguage
local function defaultFont(language)
	local path = "pd-ime/fonts/" .. language.id
	defaultFonts[path] = defaultFonts[path] or gfx.font.new(path)
	return assert(defaultFonts[path], 'pd-ime needs a font: import "' .. path .. '", or pass your own as font')
end

---A keyboard that covers the screen: call update and draw every frame until onDone. The D-pad, A, and B do everything; the crank only goes faster.
---@param config PdImeConfig
---@return PdIme
function PdIme.new(config)
	local language = config.language
	local font, labels = config.font or defaultFont(language), config.labels or language.labels
	if latest.font ~= font or latest.language ~= language or latest.labels ~= labels then
		latest = { font = font, language = language, labels = labels, pages = {}, leads = { language = {}, lower = {}, upper = {}, digits = {} }, shows = newFontCheck(font) }
	end
	local measure = config.measure or utf8.len
	local sampleWidth, sampleLength = font:getTextWidth(language.sample), math.max(1, measure(language.sample))
	-- A font without the sample may say 0. Its other characters are about as wide as they are high.
	if sampleWidth == 0 then sampleWidth = font:getHeight() end
	local self = setmetatable({
		cache = latest,
		language = language,
		font = font,
		labels = labels,
		title = config.title or "",
		text = config.text or "",
		limit = config.limit or math.floor(TEXT_WIDTH / sampleWidth) * sampleLength,
		measure = measure,
		slotWidth = sampleWidth / sampleLength,
		candidateX = math.floor((CELL_WIDTH - sampleWidth) / 2),
		lineY = math.floor((LINE_HEIGHT - font:getHeight()) / 2),
		drawFrame = config.drawFrame,
		onDone = config.onDone,
		typed = "",
		crank = 0,
		heldFrames = 0,
	}, PdIme)
	self:_open("language")
	return self
end

---@param page string
function PdIme:_open(page)
	self.page, self.keys = page, keysOf(self.cache, page)
	-- Up to two rows of characters fit above three rows of keys.
	self.keysY = ACTION_Y - self.keys.levels * ROW_HEIGHT
	self.candidateRows = math.max(1, math.floor((self.keysY - 6 - CANDIDATE_Y) / ROW_HEIGHT))
	if not self.key then
		-- Start in the middle, where every key is near.
		self.key = { level = 2, x = GRID_X + COLUMNS * CELL_WIDTH / 2, width = 0 }
	end
	self:_refresh()
end

---@param text string
---@return boolean
function PdIme:_fits(text)
	return self.measure(text) <= self.limit
end

---@param key PdImeKey
---@param hasRoom boolean Whether a usual character of this page fits
---@return boolean
function PdIme:_canPress(key, hasRoom)
	local language, typed = self.language, self.typed
	if key.text then
		if self.page ~= "language" or not language.direct then return self:_leadsOn(key, hasRoom) end
		local shown, done = language.read(typed .. key.text)
		return self:_fits(self.text .. (done or "") .. shown)
	end
	if key.page then return key.page ~= self.page end
	if key.action == "cancel" then return true end
	local finished = typed == "" or language.direct
	local text = self.text .. (language.direct and self.shown or "")
	if key.action == "space" then return finished and text ~= "" and self:_fits(text .. " ") end
	return finished and text:find("%S") ~= nil
end

local function always() return true end

---What a letter or digit leads to
local function itself(text, shows) return shows(text) and text or nil end

---Whether a key leads to a character that the font has and that fits. With a guess, a key that the font has not been asked about yet goes to the unsure ones.
---@param key PdImeKey
---@param guess boolean?
---@return boolean
function PdIme:_leadsOn(key, guess)
	local leadsTo = self.page == "language" and self.language.leadsTo or itself
	local typed, leads = self.typed .. key.text, self.cache.leads[self.page]
	if leads[typed] == nil then
		if guess ~= nil then
			if leadsTo(typed, always) then
				table.insert(self.unsure, key)
				return guess
			end
			leads[typed] = false
		else
			leads[typed] = leadsTo(typed, self.cache.shows) or false
		end
	end
	return leads[typed] and self:_fits(self.text .. leads[typed])
end

---Asks the font about the next few keys, then about the next few characters.
function PdIme:_check()
	local left = CHECKS_PER_FRAME
	while left > 0 and #self.unsure > 0 do
		local key = table.remove(self.unsure)
		self.usable[key] = self:_leadsOn(key)
		left = left - 1
	end
	while left > 0 and self.unchecked ~= "" do
		local character = utf8.char(utf8.codepoint(self.unchecked))
		self.unchecked = self.unchecked:sub(#character + 1)
		if self.cache.shows(character) and self:_fits(self.text .. character) then table.insert(self.candidates, character) end
		left = left - 1
	end
end

---Work out what can follow after every change.
function PdIme:_refresh()
	local language, typed = self.language, self.typed
	self.shown = typed == "" and "" or language.read(typed)
	self.candidates, self.unchecked, self.pick = {}, "", nil
	if self.page == "language" and language.offer and typed ~= "" then self.unchecked = language.offer(typed) end
	self.usable, self.unsure = {}, {}
	local hasRoom = self:_fits(self.text .. (self.page == "language" and language.sample or "a"))
	for _, key in ipairs(self.keys) do self.usable[key] = self:_canPress(key, hasRoom) end
	-- With nothing typed, this waits for the next frame, because opening the keyboard is slow enough.
	if typed ~= "" then self:_check() end
	self:_keepCursor()
end

---Keep the cursor on something that can be pressed.
function PdIme:_keepCursor()
	if self.pick or self.usable[self.key] then return end
	local nearest, distance
	local x, level = self.key.x + self.key.width / 2, self.key.level
	for _, key in ipairs(self.keys) do
		if key.text and self.usable[key] then
			local away = math.abs(key.x + key.width / 2 - x) + math.abs(key.level - level) * CELL_WIDTH
			if not distance or away < distance then nearest, distance = key, away end
		end
	end
	if nearest then
		self.key = nearest
		return
	end
	-- No key leads on, so the cursor goes to the first character.
	while #self.candidates == 0 and self.unchecked ~= "" do self:_check() end
	if #self.candidates > 0 then
		self.pick = 1
	else
		-- The text is full, or nothing can be typed at all.
		local accept = self.keys[#self.keys]
		self.key = self.usable[accept] and accept or self.keys[#self.keys - 1]
	end
end

---Text that is already whole stays when the player goes on to something else.
function PdIme:_settle()
	if self.language.direct then self.text = self.text .. self.shown end
	self.typed, self.shown = "", ""
end

function PdIme:_press()
	-- This press may be faster than the font.
	while #self.unsure > 0 do self:_check() end
	if not self.pick and not self.usable[self.key] then
		self:_keepCursor()
		return
	end
	local key = self.key
	if self.pick then
		self.text, self.typed = self.text .. self.candidates[self.pick], ""
	elseif key.action == "accept" or key.action == "cancel" then
		self:_settle()
		self.onDone(key.action == "accept" and self.text or nil)
		return
	elseif key.action == "space" then
		self:_settle()
		self.text = self.text .. " "
	elseif key.page then
		self:_settle()
		self:_open(key.page)
		return
	elseif self.page == "language" then
		self.typed = self.typed .. key.text
		local _, done, rest = self.language.read(self.typed)
		if done then self.text, self.typed = self.text .. done, rest end
	else
		self.text = self.text .. key.text
	end
	self:_refresh()
end

---@param text string
---@return string
local function withoutLast(text)
	return text:sub(1, utf8.offset(text, -1) - 1)
end

---@param first boolean Pressed just now, not held
function PdIme:_delete(first)
	if self.typed ~= "" then
		self.typed = withoutLast(self.typed)
	elseif self.text ~= "" then
		self.text = withoutLast(self.text)
	else
		if first then self.onDone(nil) end
		return
	end
	self:_refresh()
end

---The usable key closest to x in the first row, from there on, that has one
---@param level number
---@param step number Down is 1
---@param x number
---@return PdImeKey?
function PdIme:_closest(level, step, x)
	while level >= 0 and level <= self.keys.levels do
		local closest, distance
		for _, key in ipairs(self.keys) do
			if key.level == level and self.usable[key] then
				local away = math.abs(key.x + key.width / 2 - x)
				if not distance or away < distance then closest, distance = key, away end
			end
		end
		if closest then return closest end
		level = level - step
	end
end

---@param step number
function PdIme:_moveAcross(step)
	if self.pick then
		self.pick = math.max(1, math.min(#self.candidates, self.pick + step))
		return
	end
	local row = {}
	local current = 1
	for _, key in ipairs(self.keys) do
		if key.level == self.key.level and self.usable[key] then
			table.insert(row, key)
			if key == self.key then current = #row end
		end
	end
	self.key = row[(current - 1 + step) % #row + 1]
end

---@param step number
function PdIme:_moveDown(step)
	local x
	if self.pick then
		local lastRow = math.ceil(#self.candidates / COLUMNS)
		local pickRow = math.ceil(self.pick / COLUMNS)
		if pickRow + step <= lastRow then
			if pickRow + step >= 1 then self.pick = math.min(#self.candidates, self.pick + step * COLUMNS) end
			return
		end
		x = GRID_X + ((self.pick - 1) % COLUMNS + 0.5) * CELL_WIDTH
	else
		x = self.key.x + self.key.width / 2
		local key = self:_closest(self.key.level - step, step, x)
		if key then
			self.key = key
			return
		end
		if #self.candidates > 0 then
			self.pick = 1
			return
		end
	end
	self.pick, self.key = nil, self:_closest(step > 0 and self.keys.levels or 0, step, x)
end

---The crank goes through the characters once there are some, and through the keys before that.
---@param step number
function PdIme:_turn(step)
	if #self.candidates > 0 then
		self.pick = math.max(1, math.min(#self.candidates, (self.pick or 0) + step))
		return
	end
	local keys, current = {}, 0
	for _, key in ipairs(self.keys) do
		if key.text and self.usable[key] then
			table.insert(keys, key)
			if key == self.key then current = #keys end
		end
	end
	if #keys > 0 then self.key = keys[current == 0 and 1 or (current - 1 + step) % #keys + 1] end
end

---@param button any
---@return boolean pressed On the press itself, and again and again while held
---@return boolean first
function PdIme:_repeats(button)
	if playdate.buttonJustPressed(button) then
		self.heldButton, self.heldFrames = button, 0
		return true, true
	end
	if self.heldButton ~= button then return false, false end
	if not playdate.buttonIsPressed(button) then
		self.heldButton = nil
		return false, false
	end
	self.heldFrames = self.heldFrames + 1
	return self.heldFrames >= REPEAT_DELAY and (self.heldFrames - REPEAT_DELAY) % REPEAT_INTERVAL == 0, false
end

---@param crankChange number? Read from the crank without this
function PdIme:update(crankChange)
	if not crankChange then
		crankChange = playdate.getCrankChange()
		-- The first answer includes everything turned before the keyboard opened.
		if not self.readsCrank then self.readsCrank, crankChange = true, 0 end
	end
	if playdate.buttonJustPressed(playdate.kButtonA) then
		self:_press()
		return
	end
	self:_check()
	self:_keepCursor()
	local delete, first = self:_repeats(playdate.kButtonB)
	if delete then
		self:_delete(first)
		return
	end
	if self:_repeats(playdate.kButtonLeft) then self:_moveAcross(-1) end
	if self:_repeats(playdate.kButtonRight) then self:_moveAcross(1) end
	if self:_repeats(playdate.kButtonUp) then self:_moveDown(-1) end
	if self:_repeats(playdate.kButtonDown) then self:_moveDown(1) end
	self.crank = self.crank + crankChange
	while math.abs(self.crank) >= CRANK_STEP do
		local step = self.crank > 0 and 1 or -1
		self.crank = self.crank - step * CRANK_STEP
		self:_turn(step)
	end
end

---@param x number
---@param y number
---@param width number
local function drawCursor(x, y, width)
	gfx.fillRoundRect(x + 1, y - 1, width - 2, ROW_HEIGHT - 2, 2)
	gfx.setImageDrawMode(gfx.kDrawModeInverted)
end

function PdIme:_drawDefaultFrame(backLabel)
	local font, system = self.font, gfx.getSystemFont()
	gfx.clear(gfx.kColorWhite)
	gfx.setColor(gfx.kColorBlack)
	gfx.drawRoundRect(4, 4, 392, 232, 4)
	gfx.drawLine(4, 30, 395, 30)
	font:drawText(self.title, GRID_X, 6 + self.lineY)
	local x = GRID_X + COLUMNS * CELL_WIDTH - font:getTextWidth(backLabel)
	font:drawText(backLabel, x, 6 + self.lineY)
	system:drawText("Ⓑ", x - system:getTextWidth("Ⓑ") - 4, 6 + math.floor((LINE_HEIGHT - system:getHeight()) / 2))
end

function PdIme:_drawText()
	local font, y = self.font, TEXT_Y + self.lineY
	local textWidth, shownWidth = font:getTextWidth(self.text), font:getTextWidth(self.shown)
	-- Long text runs out on the left, so the end always shows.
	local x = math.min(GRID_X, GRID_X + TEXT_WIDTH - textWidth - shownWidth)
	gfx.setClipRect(GRID_X, TEXT_Y, TEXT_WIDTH, LINE_HEIGHT + 2)
	font:drawText(self.text, x, y)
	x = x + textWidth
	if self.typed ~= "" then
		font:drawText(self.shown, x, y)
		gfx.drawLine(x, y + font:getHeight() + 1, x + shownWidth - 1, y + font:getHeight() + 1)
		x = x + shownWidth
	end
	-- A short line for everything that still fits, except under letters that are not text yet
	if self.typed == "" or self.language.direct then
		local slotY, left = y + font:getHeight() - 2, self.limit - self.measure(self.text .. self.shown)
		while left >= 1 and x < GRID_X + TEXT_WIDTH do
			gfx.drawLine(x + 2, slotY, x + self.slotWidth - 1, slotY)
			x, left = x + self.slotWidth, left - 1
		end
	end
	gfx.clearClipRect()
end

function PdIme:_drawCandidates()
	local font, perPage = self.font, COLUMNS * self.candidateRows
	local count = #self.candidates + utf8.len(self.unchecked)
	local page = math.ceil((self.pick or 1) / perPage)
	for index = (page - 1) * perPage + 1, math.min(#self.candidates, page * perPage) do
		local place = (index - 1) % perPage
		local x = GRID_X + place % COLUMNS * CELL_WIDTH
		local y = CANDIDATE_Y + math.floor(place / COLUMNS) * ROW_HEIGHT
		if index == self.pick then drawCursor(x, y, CELL_WIDTH) end
		font:drawText(self.candidates[index], x + self.candidateX, y + self.lineY)
		gfx.setImageDrawMode(gfx.kDrawModeCopy)
	end
	if count > perPage then
		local label = page .. "/" .. math.ceil(count / perPage)
		font:drawText(label, GRID_X + COLUMNS * CELL_WIDTH - font:getTextWidth(label), TEXT_Y + self.lineY)
	elseif self.labels.hint and self.page == "language" and self.typed == "" and self:_fits(self.text .. self.language.sample) then
		font:drawText(self.labels.hint, GRID_X, CANDIDATE_Y + self.lineY)
	end
end

function PdIme:draw()
	local backLabel = (self.typed ~= "" or self.text ~= "") and self.labels.delete or self.labels.cancel
	-- Playdate keeps drawing settings from one frame to the next. The game's own come back at the end.
	gfx.pushContext()
	gfx.setDrawOffset(0, 0)
	gfx.clearClipRect()
	gfx.clearStencil()
	gfx.setColor(gfx.kColorBlack)
	gfx.setImageDrawMode(gfx.kDrawModeCopy)
	gfx.setLineWidth(1)
	gfx.setStrokeLocation(gfx.kStrokeCentered)
	gfx.pushContext()
	if self.drawFrame then
		self.drawFrame(self.title, backLabel)
	else
		self:_drawDefaultFrame(backLabel)
	end
	gfx.popContext()
	self:_drawText()
	self:_drawCandidates()
	gfx.drawLine(4, self.keysY - 6, 395, self.keysY - 6)
	for _, key in ipairs(self.keys) do
		local y = ACTION_Y - key.level * ROW_HEIGHT
		if self.usable[key] or key.page then
			if key == self.key and not self.pick then drawCursor(key.x, y, key.width) end
			self.font:drawText(key.label, key.textX, y + self.lineY)
			gfx.setImageDrawMode(gfx.kDrawModeCopy)
			if key.page == self.page then gfx.drawRoundRect(key.x + 1, y - 1, key.width - 2, ROW_HEIGHT - 2, 2) end
		else
			gfx.fillRect(key.x + key.width / 2 - 1, y + 10, 2, 2)
		end
	end
	gfx.popContext()
end
