local _, typing = ...
typing.proveTable("zh-hans-pinyin", "pd-ime/data/pinyin.lua")

local keyboard = PdIme.new({ method = "zh-hans-pinyin", onDone = function() end })
local presses = typing.type(keyboard, "jian", "剑")
assert(keyboard.text == "剑" and keyboard.typed == "" and presses <= 20, "剑 takes " .. presses .. " presses")
typing.type(keyboard, "lv", "绿")
assert(keyboard.text == "剑绿", "v stands for ü")
