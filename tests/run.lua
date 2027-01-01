-- lua tests/run.lua
local fake = dofile("tests/playdate.lua")
local typing = assert(loadfile("tests/typing.lua"))(fake)
for _, method in ipairs({ "zh-hans-pinyin", "zh-hant-zhuyin", "zh-hant-pinyin", "ja-kana", "ja-romaji", "ko-2set", "en" }) do import("pd-ime/" .. method) end
for _, name in ipairs({ "zh-hans", "zh-hant", "ja", "ko", "interface" }) do
	fake.fonts["pd-ime/fonts/" .. name] = fake.font("pd-ime/fonts/" .. name .. ".fnt")
end

for _, name in ipairs(#arg > 0 and arg or { "keyboard", "cursor", "methods", "zh-hans-pinyin", "zh-hant", "ja", "ko-2set", "docs" }) do
	assert(loadfile("tests/" .. name .. "_test.lua"))(fake, typing)
	print("ok " .. name)
end
