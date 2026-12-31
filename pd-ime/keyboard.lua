import "CoreLibs/graphics"
import "pd-ime/fonts/interface"

local gfx <const> = playdate.graphics

-- Every row is this high: the title, the text, the characters, the keys, the list. A cursor covers a line of it, and shorter fonts sit in the middle of that.
local ROW <const>, LINE_HEIGHT <const> = 26, 22
-- Between a button, an arrow, or a page number and the words next to it
local GAP <const> = 4
local ARROW_WIDTH <const> = 7
local COLUMNS <const>, ACTIONS <const> = 10, 7

---@class PdImeLayout
---@field x number The box that a frame surrounds
---@field y number
---@field width number
---@field height number
---@field left number Where the title, the text, and the keys start
---@field right number Where they end
---@field cell number Width of a character to pick and of a usual key
---@field action number Width of a key in the bottom row
---@field titleY number
---@field textY number
---@field candidatesY number
---@field actionsY number The bottom row; the other keys stand above it
---@field listX number
---@field listY number
---@field listWidth number
---@field listRows number

---Where everything goes, from the edge of the screen inwards. The rest of this file knows no other places.
---@param width number
---@param height number
---@return PdImeLayout
local function layoutFor(width, height)
	assert(width >= 400 and height >= 240, "pd-ime needs a screen of at least 400 by 240")
	local margin <const>, padding <const>, listPadding <const> = 4, 16, 10
	local box = { x = margin, y = margin, width = width - margin * 2, height = height - margin * 2 }
	local bottom, inner = box.y + box.height, box.width - padding * 2
	box.left, box.right = box.x + padding, box.x + padding + inner
	box.cell, box.action = math.floor(inner / COLUMNS), math.floor(inner / ACTIONS)
	box.titleY = box.y + 2
	box.textY = box.y + ROW + 6
	box.candidatesY = box.textY + ROW + 2
	box.actionsY = bottom - ROW - 8
	-- An arrow has room on the right of a long list.
	box.listX, box.listWidth = box.x + listPadding, box.width - listPadding * 2 - 2
	box.listY = box.y + ROW + 8
	box.listRows = math.floor((bottom - 8 - box.listY) / ROW)
	return box
end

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

---One way to type a language, from a file in pd-ime/. See AGENTS.md for how to add one.
---@class PdImeMethod
---@field id string The name of its file. Games save it to remember what the player chose.
---@field language string Its language as a BCP 47 tag, such as zh-Hant
---@field font string Its default font in pd-ime/fonts/
---@field key string What its key says
---@field name string Its name in its own language
---@field names table<string, string> Its name in other interface languages, English at least
---@field hints table<string, string>? What the player should do, in the interface languages, English at least
---@field sample string A character that fonts for other languages lack, also for the width
---@field rows string[]? Keys of its page; a space leaves a gap. More than 10 in a row get narrower. Without rows, it types on the page abc.
---@field direct boolean? What is being typed is text already, so there is nothing to pick
---@field read (fun(typed: string): shown: string, done: string?, rest: string?)? How the keys typed so far look. Text that later keys cannot change any more goes into done, and the keys left over into rest.
---@field leadsTo (fun(typed: string, shows: fun(character: string): boolean): string?)? The first character that these keys can still become and that shows, or nil at a dead end. Goes together with offer.
---@field offer (fun(typed: string): string)? The characters to pick from as one text, common ones first. The keyboard leaves out what the font lacks.

---@class PdImeKey
---@field level number Rows above the bottom row
---@field x number
---@field width number
---@field label string
---@field textX number
---@field textY number
---@field font any
---@field text string? What the key types
---@field page string?
---@field list boolean? Opens the list of methods once its own page shows
---@field action "space"|"cancel"|"accept"?

---@class PdImeConfig
---@field onDone fun(text: string?) No text when the player cancels
---@field method string? The id of the method to start with, such as the player's last choice
---@field methods string[]? The ids of the methods in the list; all imported ones without this
---@field onSwitch fun(method: string)? Gets the id of the method that the player switched to
---@field font any? Your own font, in place of the default fonts
---@field title string?
---@field text string? Text to start from
---@field minLength number? Shortest text that can be accepted; 1 without this
---@field maxLength number? Longest text; what fits on the line without this
---@field measure (fun(text: string): number)? How text counts towards both lengths; characters without this
---@field drawFrame fun(x: number, y: number, width: number, height: number)? Draws what is behind the keyboard, with a frame around this box
---@field width number? Size of the screen; 400 by 240 without this
---@field height number?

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
---@field page "method"|"lower"|"upper"|"digits"
---@field method PdImeMethod
---@field interface string Language of the keyboard's own words
---@field list number? Where the cursor is in the list of methods, while it is open
---@field nameFont any? For the names on the right of the list
---@field fontOf table<string, any> The font of each character of the text, when several fonts are at work
---@field unplaced string Characters of the title and the text that still need their font
PdIme = {}
PdIme.__index = PdIme
PdIme.version = "0.1.0"

---The imported methods, in the order of the list. Each is also there under its id.
---@type table<number|string, PdImeMethod>
PdIme.methods = {}

---The keyboard's own words in each interface language, by BCP 47 tag
---@type table<string, table<string, string>>
PdIme.interfaces = import "pd-ime/interface"

---@type string?
local chosenInterface

---@param method PdImeMethod
function PdIme.addMethod(method)
	table.insert(PdIme.methods, method)
	PdIme.methods[method.id] = method
end

---Sets the language of the keyboard's own words, at any time. Without it, they follow the language being typed.
---@param language string? One from PdIme.interfaces; English for any other
function PdIme.setInterface(language) chosenInterface = language end

---@param method PdImeMethod
---@return string
local function interfaceFor(method)
	local language = chosenInterface or method.language
	return PdIme.interfaces[language] and language or "en"
end

---Measured keys of the keyboard opened last, for the next one that looks the same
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

---Font checks remember their answers, so each font has one.
local checks = setmetatable({}, { __mode = "k" })

---@return fun(character: string): boolean
local function checkOf(font)
	checks[font] = checks[font] or newFontCheck(font)
	return checks[font]
end

---@param font any
---@param text string
local function showsAll(font, text)
	local shows = checkOf(font)
	for _, codepoint in utf8.codes(text) do
		if not shows(utf8.char(codepoint)) then return false end
	end
	return true
end

-- Methods with the same characters share a font.
local defaultFonts = {}

---@param name string
local function findDefaultFont(name)
	local path = "pd-ime/fonts/" .. name
	defaultFonts[path] = defaultFonts[path] or gfx.font.new(path)
	return defaultFonts[path]
end

---@param name string
local function defaultFont(name)
	return assert(findDefaultFont(name), 'pd-ime needs a font: import "pd-ime/fonts/' .. name .. '", or pass your own as font')
end

---@param font any
---@return number y Where its text starts in a line
local function lineOf(font) return math.floor((LINE_HEIGHT - font:getHeight()) / 2) end

local function addKey(keys, key, font, textY)
	key.font, key.textY = font, textY
	key.textX = key.x + math.floor((key.width - font:getTextWidth(key.label) - (key.list and GAP + ARROW_WIDTH or 0)) / 2)
	table.insert(keys, key)
end

---Each page is measured when it first shows, because all of them at once take too long for one frame.
---@param cache table
---@param page string
---@return PdImeKey[]
local function keysOf(cache, page)
	if cache.pages[page] then return cache.pages[page] end
	local layout = cache.layout
	-- The letter spacing of the game counts in every width.
	local tracking = gfx.getFontTracking()
	gfx.setFontTracking(0)
	if not cache.actions then
		cache.actions = {}
		local method, words = cache.method, cache.words
		local actions = {
			{ page = method.rows and "method", list = cache.switches, label = method.key },
			{ page = "lower", label = "abc" },
			{ page = "upper", label = "ABC" },
			{ page = "digits", label = "123" },
			{ action = "space", label = words.space },
			{ action = "cancel", label = words.cancel },
			{ action = "accept", label = words.accept },
		}
		-- One word that is too wide for its key in your own font makes the whole row small, so it keeps one size.
		local first, others, wide, labels = cache.font, cache.wordFont, false, ""
		for _, key in ipairs(cache.own and actions or {}) do
			wide = wide or others:getTextWidth(key.label) + (key.list and GAP + ARROW_WIDTH or 0) > layout.action - GAP * 2
			labels = labels .. key.label
		end
		-- The small font may lack letters of the game's own words. Too wide is better than gaps.
		if wide and showsAll(defaultFont("interface"), labels) then first, others = defaultFont("interface"), defaultFont("interface") end
		local firstY, othersY = lineOf(first), lineOf(others)
		local actionsX = layout.left + math.floor((layout.right - layout.left - ACTIONS * layout.action) / 2)
		for index, key in ipairs(actions) do
			key.level, key.width = 0, layout.action
			key.x = actionsX + (index - 1) * key.width
			addKey(cache.actions, key, index == 1 and first or others, index == 1 and firstY or othersY)
		end
	end
	local rows, keys, textY = LATIN_PAGES[page] or cache.method.rows, {}, lineOf(cache.font)
	for row, letters in ipairs(rows) do
		local count = utf8.len(letters)
		local width = math.min(layout.cell, math.floor((layout.right - layout.left) / count))
		local x = (layout.left + layout.right - count * width) / 2
		for _, codepoint in utf8.codes(letters) do
			local letter = utf8.char(codepoint)
			if letter ~= " " then
				addKey(keys, { level = #rows + 1 - row, x = x, width = width, label = letter, text = letter }, cache.font, textY)
			end
			x = x + width
		end
	end
	for _, key in ipairs(cache.actions) do table.insert(keys, key) end
	gfx.setFontTracking(tracking)
	keys.levels = #rows
	cache.pages[page] = keys
	return keys
end

---Give a method its three answers from a table that write_table in tools/sources.py makes.
---@param method PdImeMethod
---@param words {characters: table<string, string>, next: table<string, string>} The characters each syllable stands for, common ones first, and the keys that can follow the start of a syllable
function PdIme.useTable(method, words)
	function method.read(typed) return typed end

	function method.offer(typed) return words.characters[typed] or "" end

	function method.leadsTo(typed, shows)
		local characters, next = words.characters[typed], words.next[typed]
		if characters then
			for _, codepoint in utf8.codes(characters) do
				local character = utf8.char(codepoint)
				if shows(character) then return character end
			end
		end
		if next then
			for _, codepoint in utf8.codes(next) do
				local character = method.leadsTo(typed .. utf8.char(codepoint), shows)
				if character then return character end
			end
		end
	end
end

---Remembers which default font has a character.
---@param fontOf table<string, any>
---@param character string
---@param first any The font to ask first, and to use if none has it
local function place(fontOf, character, first)
	if fontOf[character] then return end
	fontOf[character] = first
	-- Every default font has the Latin letters.
	if #character == 1 or checkOf(first)(character) then return end
	for _, method in ipairs(PdIme.methods) do
		local font = findDefaultFont(method.font)
		if font and font ~= first and checkOf(font)(character) then
			fontOf[character] = font
			return
		end
	end
end

---@param config PdImeConfig
---@return PdImeMethod[]
---@return PdImeMethod first
local function chooseMethods(config)
	local methods, saved, fits = {}, nil, nil
	for _, method in ipairs(config.methods or PdIme.methods) do
		if config.methods then method = assert(PdIme.methods[method], 'pd-ime needs its method: import "pd-ime/' .. method .. '"') end
		table.insert(methods, method)
		if method.id == config.method then saved = method end
		if method.language == chosenInterface and not fits then fits = method end
	end
	-- A saved choice may be from a version of the game with other methods.
	local first = assert(saved or fits or methods[1], 'pd-ime needs a method: import "pd-ime/zh-hans-pinyin" or another one')
	if config.font and #methods > 1 then
		-- Your own font may lack that language, so the next best one comes first.
		local shows = checkOf(config.font)
		if not shows(first.sample) and fits and shows(fits.sample) then first = fits end
		for _, method in ipairs(methods) do
			if shows(first.sample) then break end
			if shows(method.sample) then first = method end
		end
	end
	return methods, first
end

---A keyboard that covers the screen: call update and draw every frame until onDone. The D-pad, A, and B do everything; the crank only goes faster.
---@param config PdImeConfig
---@return PdIme
function PdIme.new(config)
	assert(not (config.minLength and config.maxLength) or config.minLength <= config.maxLength, "pd-ime: minLength is more than maxLength")
	local methods, first = chooseMethods(config)
	local self = setmetatable({
		methods = methods,
		ownFont = config.font,
		-- Your own font may not have every language in the list.
		unsorted = config.font ~= nil and #methods > 1,
		-- Each default font has the characters of its own language only.
		mixes = not config.font and #PdIme.methods > 1,
		title = config.title or "",
		text = config.text or "",
		layout = layoutFor(config.width or 400, config.height or 240),
		minLength = config.minLength or 1,
		maxLength = config.maxLength,
		measure = config.measure or utf8.len,
		drawFrame = config.drawFrame,
		onDone = config.onDone,
		onSwitch = config.onSwitch,
		typed = "",
		crank = 0,
		heldFrames = 0,
		fontOf = {},
	}, PdIme)
	self.unplaced = self.mixes and (self.drawFrame and "" or self.title) .. self.text or ""
	self:_use(first)
	return self
end

---Types with a method from now on.
---@param method PdImeMethod
---@param page string?
function PdIme:_use(method, page)
	local font, wordFont = self.ownFont or defaultFont(method.font), self.ownFont or defaultFont("interface")
	local interface, switches = interfaceFor(method), #self.methods > 1
	local words = setmetatable({}, { __index = function(_, name) return PdIme.interfaces[interface][name] or PdIme.interfaces.en[name] end })
	-- A game may change the words between two keyboards.
	local labels = table.concat({ words.space, words.cancel, words.accept }, "\n")
	if latest.labels ~= labels or latest.font ~= font or latest.wordFont ~= wordFont or latest.method ~= method or latest.interface ~= interface or latest.switches ~= switches or latest.layout.width ~= self.layout.width then
		latest = {
			font = font,
			wordFont = wordFont,
			own = self.ownFont ~= nil,
			method = method,
			interface = interface,
			switches = switches,
			layout = self.layout,
			words = words,
			labels = labels,
			pages = {},
			leads = { method = {}, lower = {}, upper = {}, digits = {} },
			shows = checkOf(font),
		}
	end
	self.method, self.interface, self.font, self.wordFont, self.cache, self.words = method, interface, font, wordFont, latest, latest.words
	local layout = self.layout
	-- The text leaves room for a page number such as 12/24.
	self.textWidth = layout.right - layout.left - GAP * 2 - 5 * font:getTextWidth("0")
	local sampleWidth, sampleLength = font:getTextWidth(method.sample), math.max(1, self.measure(method.sample))
	-- A font without the sample may say 0. Its other characters are about as wide as they are high.
	if sampleWidth == 0 then sampleWidth = font:getHeight() end
	if not self.maxLength then
		-- After a switch, the characters may be wider.
		local characters, longest = math.floor(self.textWidth / (switches and math.max(sampleWidth, font:getHeight()) or sampleWidth)), sampleLength
		for _, other in ipairs(self.methods) do longest = math.max(longest, self.measure(other.sample)) end
		self.maxLength = math.max(self.minLength, characters * longest)
	end
	self.slotWidth = sampleWidth / sampleLength
	self.candidateX = math.floor((layout.cell - sampleWidth) / 2)
	-- Ten characters stand in the middle, like the keys.
	self.candidatesX = layout.left + math.floor((layout.right - layout.left - COLUMNS * layout.cell) / 2)
	self.lineY, self.nameFont = lineOf(font), nil
	self:_open(page or method.rows and "method" or "lower")
end

---@param text string
function PdIme:_add(text)
	self.text = self.text .. text
	if self.mixes then
		for _, codepoint in utf8.codes(text) do self.fontOf[utf8.char(codepoint)] = self.font end
	end
end

---@param page string
function PdIme:_open(page)
	self.page, self.keys = page, keysOf(self.cache, page)
	local layout = self.layout
	self.keysY = layout.actionsY - self.keys.levels * ROW
	self.candidateRows = math.floor((self.keysY - 6 - layout.candidatesY) / ROW)
	if not self.key then
		-- Start in the middle, where every key is near.
		self.key = { level = 2, x = (layout.left + layout.right) / 2, width = 0 }
	end
	self:_refresh()
end

---@param text string
---@return boolean
function PdIme:_fits(text)
	return self.measure(text) <= self.maxLength
end

---@param key PdImeKey
---@param hasRoom boolean Whether a usual character of this page fits
---@return boolean
function PdIme:_canPress(key, hasRoom)
	local method, typed = self.method, self.typed
	if key.text then
		if self.page ~= "method" or not method.direct then return self:_leadsOn(key, hasRoom) end
		local shown, done = method.read(typed .. key.text)
		return self:_fits(self.text .. (done or "") .. shown)
	end
	if key.page and key.page ~= self.page then return true end
	if not key.action then return key.list == true end
	if key.action == "cancel" then return true end
	local finished = typed == "" or method.direct
	local text = self.text .. (method.direct and self.shown or "")
	if key.action == "space" then return finished and text ~= "" and self:_fits(text .. " ") end
	return finished and self.measure(text) >= self.minLength and (text == "" or text:find("%S") ~= nil)
end

local function always() return true end

---What a letter or digit leads to
local function itself(text, shows) return shows(text) and text or nil end

---Whether a key leads to a character that the font has and that fits. With a guess, a key that the font has not been asked about yet goes to the unsure ones.
---@param key PdImeKey
---@param guess boolean?
---@return boolean
function PdIme:_leadsOn(key, guess)
	local leadsTo = self.page == "method" and self.method.leadsTo or itself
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

---Leaves out the methods whose characters your own font lacks.
function PdIme:_sort()
	self.unsorted = false
	local methods = {}
	for _, method in ipairs(self.methods) do
		if method == self.method or self.cache.shows(method.sample) then table.insert(methods, method) end
	end
	if #methods < #self.methods then
		self.methods = methods
		self:_use(self.method, self.page)
	end
end

---Asks the font about the next few keys, then about the next few characters.
function PdIme:_check()
	if self.unsorted then self:_sort() end
	local left = CHECKS_PER_FRAME
	while left > 0 and self.unplaced ~= "" do
		local character = utf8.char(utf8.codepoint(self.unplaced))
		self.unplaced = self.unplaced:sub(#character + 1)
		place(self.fontOf, character, self.font)
		left = left - 1
	end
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
	local method, typed = self.method, self.typed
	self.shown = typed == "" and "" or method.read(typed)
	self.candidates, self.unchecked, self.pick = {}, "", nil
	if self.page == "method" and method.offer and typed ~= "" then self.unchecked = method.offer(typed) end
	self.usable, self.unsure = {}, {}
	local hasRoom = self:_fits(self.text .. (self.page == "method" and method.sample or "a"))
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
			local away = math.abs(key.x + key.width / 2 - x) + math.abs(key.level - level) * self.layout.cell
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
	if self.method.direct then self:_add(self.shown) end
	self.typed, self.shown = "", ""
end

---@param method PdImeMethod
function PdIme:_switch(method)
	while self.unplaced ~= "" do self:_check() end
	self:_settle()
	self.key, self.pick = nil, nil
	self:_use(method)
	if self.onSwitch then self.onSwitch(method.id) end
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
		self:_add(self.candidates[self.pick])
		self.typed = ""
	elseif key.action == "accept" or key.action == "cancel" then
		self:_settle()
		self.onDone(key.action == "accept" and self.text or nil)
		return
	elseif key.action == "space" then
		self:_settle()
		self:_add(" ")
	elseif key.page and key.page ~= self.page then
		self:_settle()
		-- From where the key was, the cursor goes on to the nearest letter.
		self.key = { level = key.level, x = key.x, width = key.width }
		self:_open(key.page)
		return
	elseif key.list then
		for index, method in ipairs(self.methods) do
			if method == self.method then self.list = index end
		end
		self.heldButton, self.crank = nil, 0
		return
	elseif self.page == "method" then
		self.typed = self.typed .. key.text
		local _, done, rest = self.method.read(self.typed)
		if done then
			self:_add(done)
			self.typed = rest
		end
	else
		self:_add(key.text)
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
		x = self.candidatesX + ((self.pick - 1) % COLUMNS + 0.5) * self.layout.cell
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

---@param crankChange number
---@return number steps
function PdIme:_crankSteps(crankChange)
	self.crank = self.crank + crankChange
	local steps = math.floor(math.abs(self.crank) / CRANK_STEP) * (self.crank > 0 and 1 or -1)
	self.crank = self.crank - steps * CRANK_STEP
	return steps
end

---@param crankChange number
function PdIme:_updateList(crankChange)
	if playdate.buttonJustPressed(playdate.kButtonA) then
		local method = self.methods[self.list]
		self.list, self.heldButton = nil, nil
		if method ~= self.method then self:_switch(method) end
		return
	end
	if playdate.buttonJustPressed(playdate.kButtonB) then
		-- Holding B from here on deletes nothing.
		self.list, self.heldButton = nil, nil
		return
	end
	local step = self:_crankSteps(crankChange)
	if self:_repeats(playdate.kButtonUp) then step = step - 1 end
	if self:_repeats(playdate.kButtonDown) then step = step + 1 end
	self.list = (self.list - 1 + step) % #self.methods + 1
end

---@param crankChange number? Read from the crank without this
function PdIme:update(crankChange)
	if not crankChange then
		crankChange = playdate.getCrankChange()
		-- The first answer includes everything turned before the keyboard opened.
		if not self.readsCrank then self.readsCrank, crankChange = true, 0 end
	end
	if interfaceFor(self.method) ~= self.interface then self:_use(self.method, self.page) end
	if self.list then
		self:_updateList(crankChange)
		return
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
	local steps = self:_crankSteps(crankChange)
	for _ = 1, math.abs(steps) do self:_turn(steps > 0 and 1 or -1) end
end

---@param x number
---@param y number
---@param width number
local function drawCursor(x, y, width)
	gfx.fillRoundRect(x + 1, y - 1, width - 2, ROW - 2, 2)
	gfx.setImageDrawMode(gfx.kDrawModeInverted)
end

---The characters of a text in pieces of one font each
---@param text string
---@param fontOf table<string, any>
---@param usual any The font of characters that are not in fontOf
---@return {font: any, text: string}[]
---@return number width
local function piecesOf(text, fontOf, usual)
	if next(fontOf) == nil then return { { font = usual, text = text } }, usual:getTextWidth(text) end
	local pieces, width = {}, 0
	for _, codepoint in utf8.codes(text) do
		local character = utf8.char(codepoint)
		local font, last = fontOf[character] or usual, pieces[#pieces]
		if last and last.font == font then
			last.text = last.text .. character
		else
			table.insert(pieces, { font = font, text = character })
		end
	end
	for _, piece in ipairs(pieces) do width = width + piece.font:getTextWidth(piece.text) end
	return pieces, width
end

---@param pieces {font: any, text: string}[]
---@param x number
---@param y number
local function drawPieces(pieces, x, y)
	for _, piece in ipairs(pieces) do
		piece.font:drawText(piece.text, x, y)
		x = x + piece.font:getTextWidth(piece.text)
	end
end

-- For PdIme.drawText
local drawnWith = {}

---Draws what players typed, each character in a default font that has it. Games with one font for all their languages do not need this.
---@param text string
---@param x number
---@param y number
---@return number width
function PdIme.drawText(text, x, y)
	local usual = defaultFont("interface")
	for _, codepoint in utf8.codes(text) do place(drawnWith, utf8.char(codepoint), usual) end
	local pieces, width = piecesOf(text, drawnWith, usual)
	drawPieces(pieces, x, y)
	return width
end

---@param x number
---@param y number Its long side
---@param step number Down is 1
local function drawArrow(x, y, step)
	for row = 0, 3 do gfx.fillRect(x + row, y + row * step, 7 - row * 2, 1) end
end

---@param layout PdImeLayout
local function drawDefaultFrame(layout)
	gfx.clear(gfx.kColorWhite)
	gfx.drawRoundRect(layout.x, layout.y, layout.width, layout.height, 4)
end

---The title on the left, and on the right what B does
function PdIme:_drawTitle()
	local layout, words, font, system = self.layout, self.words, self.wordFont, gfx.getSystemFont()
	local back = self.list and words.back or (self.typed ~= "" or self.text ~= "") and words.delete or words.cancel
	local backX = layout.right - font:getTextWidth(back)
	local buttonX = backX - GAP - system:getTextWidth("Ⓑ")
	font:drawText(back, backX, layout.titleY + lineOf(font))
	system:drawText("Ⓑ", buttonX, layout.titleY + lineOf(system))
	gfx.drawLine(layout.x, layout.y + ROW, layout.x + layout.width - 1, layout.y + ROW)
	-- A long title ends before the button.
	gfx.setClipRect(layout.left, layout.titleY, buttonX - GAP - layout.left, LINE_HEIGHT)
	if self.list then
		font:drawText(words.title, layout.left, layout.titleY + lineOf(font))
	else
		drawPieces(piecesOf(self.title, self.fontOf, self.font), layout.left, layout.titleY + self.lineY)
	end
	gfx.clearClipRect()
end

function PdIme:_drawText()
	local font, left, y = self.font, self.layout.left, self.layout.textY + self.lineY
	local pieces, textWidth = piecesOf(self.text, self.fontOf, font)
	local shownWidth = font:getTextWidth(self.shown)
	-- Long text runs out on the left, so the end always shows.
	local x = math.min(left, left + self.textWidth - textWidth - shownWidth)
	gfx.setClipRect(left, self.layout.textY, self.textWidth, LINE_HEIGHT + 2)
	drawPieces(pieces, x, y)
	x = x + textWidth
	if self.typed ~= "" then
		font:drawText(self.shown, x, y)
		gfx.drawLine(x, y + font:getHeight() + 1, x + shownWidth - 1, y + font:getHeight() + 1)
		x = x + shownWidth
	end
	-- A short line for everything that still fits, except under letters that are not text yet
	if self.typed == "" or self.method.direct then
		local slotY, free = y + font:getHeight() - 2, self.maxLength - self.measure(self.text .. self.shown)
		while free >= 1 and x < left + self.textWidth do
			gfx.drawLine(x + 2, slotY, x + self.slotWidth - 1, slotY)
			x, free = x + self.slotWidth, free - 1
		end
	end
	gfx.clearClipRect()
end

function PdIme:_drawCandidates()
	local layout, font, perPage = self.layout, self.font, COLUMNS * self.candidateRows
	local count = #self.candidates + utf8.len(self.unchecked)
	local page = math.ceil((self.pick or 1) / perPage)
	for index = (page - 1) * perPage + 1, math.min(#self.candidates, page * perPage) do
		local place = (index - 1) % perPage
		local x = self.candidatesX + place % COLUMNS * layout.cell
		local y = layout.candidatesY + math.floor(place / COLUMNS) * ROW
		if index == self.pick then drawCursor(x, y, layout.cell) end
		font:drawText(self.candidates[index], x + self.candidateX, y + self.lineY)
		gfx.setImageDrawMode(gfx.kDrawModeCopy)
	end
	if count > perPage then
		local label = page .. "/" .. math.ceil(count / perPage)
		font:drawText(label, layout.right - font:getTextWidth(label), layout.textY + self.lineY)
	elseif self.method.hints and self.page == "method" and self.typed == "" and self:_fits(self.text .. self.method.sample) then
		self.wordFont:drawText(self.method.hints[self.interface] or self.method.hints.en, layout.left, layout.candidatesY + lineOf(self.wordFont))
	end
end

---@param method PdImeMethod
---@return string? name Its name in the interface language, unless that is its own language
function PdIme:_nameOf(method)
	return method.language ~= self.interface and (method.names[self.interface] or method.names.en) or nil
end

function PdIme:_drawList()
	-- Your own font hardly has every script, so the languages' own names stay in the default one.
	local names = defaultFont("interface")
	local listX, listY, listWidth = self.layout.listX, self.layout.listY, self.layout.listWidth
	local namesY = lineOf(names)
	if not self.nameFont then
		-- One name that is too long in your own font makes all of them small, if the small font has every letter.
		local wide, all = false, ""
		for _, method in ipairs(self.methods) do
			local name = self:_nameOf(method) or ""
			wide = wide or names:getTextWidth(method.name) + self.wordFont:getTextWidth(name) > listWidth - 44
			all = all .. name
		end
		self.nameFont = wide and showsAll(names, all) and names or self.wordFont
	end
	local nameFont, nameY = self.nameFont, lineOf(self.nameFont)
	local rows = math.min(self.layout.listRows, #self.methods)
	local above = math.max(0, math.min(self.list - 1 - math.floor(rows / 2), #self.methods - rows))
	for row = 1, rows do
		local method, y = self.methods[above + row], listY + (row - 1) * ROW
		local selected = above + row == self.list
		if selected then drawCursor(listX, y, listWidth) end
		names:drawText(method.name, listX + 26, y + namesY)
		local name = self:_nameOf(method)
		if name then nameFont:drawText(name, listX + listWidth - 10 - nameFont:getTextWidth(name), y + nameY) end
		gfx.setImageDrawMode(gfx.kDrawModeCopy)
		if method == self.method then
			gfx.setColor(selected and gfx.kColorWhite or gfx.kColorBlack)
			for line = 0, 1 do
				gfx.drawLine(listX + 8, y + 11 + line, listX + 11, y + 14 + line)
				gfx.drawLine(listX + 11, y + 14 + line, listX + 17, y + 8 + line)
			end
			gfx.setColor(gfx.kColorBlack)
		end
	end
	local x = listX + listWidth + 1
	if above > 0 then drawArrow(x, listY + 4, -1) end
	if above + rows < #self.methods then drawArrow(x, listY + rows * ROW - 10, 1) end
end

function PdIme:draw()
	local layout = self.layout
	-- Playdate keeps drawing settings from one frame to the next. The game's own come back at the end.
	gfx.pushContext()
	gfx.setDrawOffset(0, 0)
	gfx.clearClipRect()
	gfx.clearStencil()
	gfx.setColor(gfx.kColorBlack)
	gfx.setImageDrawMode(gfx.kDrawModeCopy)
	gfx.setLineWidth(1)
	gfx.setStrokeLocation(gfx.kStrokeCentered)
	gfx.setFontTracking(0)
	gfx.pushContext()
	if self.drawFrame then
		self.drawFrame(layout.x, layout.y, layout.width, layout.height)
	else
		drawDefaultFrame(layout)
	end
	gfx.popContext()
	self:_drawTitle()
	if self.list then
		self:_drawList()
	else
		self:_drawText()
		self:_drawCandidates()
		self:_drawKeys()
	end
	gfx.popContext()
end

function PdIme:_drawKeys()
	local layout = self.layout
	gfx.drawLine(layout.x, self.keysY - 6, layout.x + layout.width - 1, self.keysY - 6)
	for _, key in ipairs(self.keys) do
		local y = layout.actionsY - key.level * ROW
		if self.usable[key] or key.page then
			local selected = key == self.key and not self.pick
			if selected then drawCursor(key.x, y, key.width) end
			key.font:drawText(key.label, key.textX, y + key.textY)
			gfx.setImageDrawMode(gfx.kDrawModeCopy)
			if key.list then
				local x = key.textX + key.font:getTextWidth(key.label) + GAP
				if selected then gfx.setColor(gfx.kColorWhite) end
				drawArrow(x, y + 9, 1)
				gfx.setColor(gfx.kColorBlack)
			end
			if key.page == self.page then gfx.drawRoundRect(key.x + 1, y - 1, key.width - 2, ROW - 2, 2) end
		else
			gfx.fillRect(key.x + key.width / 2 - 1, y + 10, 2, 2)
		end
	end
end
