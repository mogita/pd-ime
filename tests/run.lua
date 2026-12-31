-- lua tests/run.lua
local fake = dofile("tests/playdate.lua")
local typing = assert(loadfile("tests/typing.lua"))(fake)
for _, language in ipairs({ "zh-hans", "zh-hant", "zh-hant-pinyin", "ko" }) do import("pd-ime/" .. language) end
for _, name in ipairs({ "zh-hans", "zh-hant", "ko" }) do
	fake.fonts["pd-ime/fonts/" .. name] = fake.font("pd-ime/fonts/" .. name .. ".fnt")
end

-- The default font shows everything on the keys and in the labels.
for name, language in pairs(PdIme) do
	if type(language) == "table" and language.rows then
		local font = fake.fonts["pd-ime/fonts/" .. language.id]
		local shown = table.concat(language.rows)
		for _, label in pairs(language.labels) do shown = shown .. label end
		for _, codepoint in utf8.codes(shown) do assert(font.widths[utf8.char(codepoint)], name .. ": the font cannot show " .. utf8.char(codepoint)) end
	end
end

for _, name in ipairs(#arg > 0 and arg or { "keyboard", "zh-hans", "zh-hant", "ko" }) do
	assert(loadfile("tests/" .. name .. "_test.lua"))(fake, typing)
	print("ok " .. name)
end
