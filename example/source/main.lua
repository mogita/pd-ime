import "pd-ime/zh-hans-pinyin"
import "pd-ime/fonts/zh-hans"
import "pd-ime/zh-hant-zhuyin"
import "pd-ime/zh-hant-pinyin"
import "pd-ime/fonts/zh-hant"
import "pd-ime/ja-kana"
import "pd-ime/ja-romaji"
import "pd-ime/fonts/ja"
import "pd-ime/ko-2set"
import "pd-ime/fonts/ko"
import "pd-ime/en"

local gfx <const> = playdate.graphics

-- What a game would translate itself. Up and down stand for its language setting.
local LANGUAGES <const> = {
	{ "en", "Name", "Ⓐ Type" },
	{ "zh-Hans", "名字", "Ⓐ" },
	{ "zh-Hant", "名字", "Ⓐ" },
	{ "ja", "名前", "Ⓐ" },
	{ "ko", "이름", "Ⓐ" },
}
local selected = 1
local name = ""
-- The method the player used last. A real game saves it.
---@type string?
local method
---@type PdIme?
local keyboard

local function askName()
	keyboard = PdIme.new({
		method = method,
		title = LANGUAGES[selected][2],
		text = name,
		maxLength = 8,
		onSwitch = function(id) method = id end,
		onDone = function(text)
			name = text or name
			keyboard = nil
		end,
	})
end

function playdate.update()
	if keyboard then
		keyboard:update()
		-- onDone may just have closed it.
		if keyboard then keyboard:draw() end
		return
	end
	local before = selected
	if playdate.buttonJustPressed(playdate.kButtonUp) then selected = math.max(1, selected - 1) end
	if playdate.buttonJustPressed(playdate.kButtonDown) then selected = math.min(#LANGUAGES, selected + 1) end
	if selected ~= before then PdIme.setInterface(LANGUAGES[selected][1]) end
	if playdate.buttonJustPressed(playdate.kButtonA) then askName() end
	gfx.clear()
	for index, language in ipairs(LANGUAGES) do
		local y = 20 + index * 34
		if index == selected then gfx.fillTriangle(40, y, 40, y + 12, 48, y + 6) end
		PdIme.drawText(language[2] .. ": " .. name, 60, y)
	end
	gfx.getSystemFont():drawText(LANGUAGES[selected][3], 300, 210)
end

PdIme.setInterface(LANGUAGES[selected][1])
