local _, typing = ...
typing.proveTable(PdIme.zhHans, "pd-ime/data/pinyin.lua")

local keyboard = PdIme.new({ language = PdIme.zhHans, onDone = function() end })
local presses = typing.type(keyboard, "jian", "剑")
assert(keyboard.text == "剑" and keyboard.typed == "" and presses <= 20, "剑 takes " .. presses .. " presses")
typing.type(keyboard, "lv", "绿")
assert(keyboard.text == "剑绿", "v stands for ü")
