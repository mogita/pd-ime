-- lua tests/run.lua
local fake = dofile("tests/playdate.lua")
local typing = assert(loadfile("tests/typing.lua"))(fake)
for _, language in ipairs({ "zh-hans", "ko" }) do
	import("pd-ime/" .. language)
	fake.fonts["pd-ime/fonts/" .. language] = fake.font("pd-ime/fonts/" .. language .. ".fnt")
end

for _, name in ipairs(#arg > 0 and arg or { "keyboard", "zh-hans", "ko" }) do
	assert(loadfile("tests/" .. name .. "_test.lua"))(fake, typing)
	print("ok " .. name)
end
