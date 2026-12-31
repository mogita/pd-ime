import "pd-ime/zh-hans"
import "pd-ime/fonts/zh-hans"
import "pd-ime/zh-hant"
import "pd-ime/fonts/zh-hant"
import "pd-ime/ko"
import "pd-ime/fonts/ko"

local gfx <const> = playdate.graphics

local LANGUAGES <const> = { { PdIme.zhHans, "简体名字" }, { PdIme.zhHant, "繁體名字" }, { PdIme.ko, "이름" } }
local names = { "", "", "" }
local selected = 1
---@type PdIme?
local keyboard

local function open()
	local language, title = table.unpack(LANGUAGES[selected])
	keyboard = PdIme.new({
		language = language,
		title = title,
		text = names[selected],
		limit = 8,
		onDone = function(text)
			names[selected] = text or names[selected]
			keyboard = nil
		end,
	})
end

local fonts = { gfx.font.new("pd-ime/fonts/zh-hans"), gfx.font.new("pd-ime/fonts/zh-hant"), gfx.font.new("pd-ime/fonts/ko") }

function playdate.update()
	if keyboard then
		keyboard:update()
		-- onDone may just have closed it.
		if keyboard then keyboard:draw() end
		return
	end
	if playdate.buttonJustPressed(playdate.kButtonUp) then selected = math.max(1, selected - 1) end
	if playdate.buttonJustPressed(playdate.kButtonDown) then selected = math.min(#LANGUAGES, selected + 1) end
	if playdate.buttonJustPressed(playdate.kButtonA) then open() end
	gfx.clear()
	for index, font in ipairs(fonts) do
		local y = 40 + index * 40
		if index == selected then gfx.fillTriangle(40, y, 40, y + 12, 48, y + 6) end
		font:drawText(LANGUAGES[index][2] .. ": " .. names[index], 60, y)
	end
	gfx.getSystemFont():drawText("Ⓐ type", 300, 210)
end
