-- lua tests/packed.lua <main.pdz>: what the compiler put into a game, as "code:<path>", "font:<path>", or "other:<path>"
-- Seen with SDK 3.1: 7 is a font, 8 one with characters above U+FFFF. A font picture without its .fnt file is 3.
local KINDS <const> = { [1] = "code:", [7] = "font:", [8] = "font:" }
local file = assert(io.open(arg[1], "rb"))
local pdz = file:read("a")
file:close()
assert(pdz:sub(1, 12) == "Playdate PDZ", "not a pdz file")
local position = 16
while position < #pdz do
	-- Each entry has a type, where the highest bit means compressed, a size of three bytes, and a name. The content starts at the next multiple of four.
	local kind, size, name = string.unpack("<BI3z", pdz, position + 1)
	print((KINDS[kind & 0x7F] or "other:") .. name)
	position = ((position + 4 + #name + 1 + 3) & ~3) + size
end
