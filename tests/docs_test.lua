-- The docs must stay true: every link leads somewhere, every option is in the API reference, and the translations of the README have the code, links, and sizes of the English one.
local READMES <const> = { "README.md", "README.zh-Hans.md", "README.zh-Hant.md", "README.ja.md", "README.ko.md" }
local DOCS <const> = { "AGENTS.md", "CHANGELOG.md", "docs/installation.md", "docs/api.md", "docs/customization.md", "docs/love.md", "docs/testing.md", "docs/contributing.md" }

local function read(path)
	local file = assert(io.open(path))
	local text = file:read("a")
	file:close()
	return text
end

---The anchors that GitHub gives the headings of a file.
local function anchors(path)
	local found = {}
	for heading in read(path):gsub("```.-```", ""):gmatch("\n#+ ([^\n]+)") do
		found[heading:lower():gsub("[^%w%s_\x80-\xff-]", ""):gsub(" ", "-")] = true
	end
	return found
end

---What has to be the same in every language. Code may differ in its comments, texts, and in which language it takes.
local function facts(text)
	local code, links, sizes = {}, {}, {}
	local prose = text:gsub("```.-```", function(block)
		code[#code + 1] = block:gsub("%s*%-%- [^\n]*", ""):gsub('"[^"\n]*"', '""'):gsub("pd%-ime%-[%w-]+%.zip", "zip")
		return ""
	end)
	for link in prose:gmatch("%]%(([^)]+)%)") do
		if not link:find("^README") then links[#links + 1] = link end
	end
	for size in prose:gmatch("%d+ KB") do sizes[#sizes + 1] = size end
	return { code = table.concat(code, "\n"), links = table.concat(links, "\n"), sizes = table.concat(sizes, " ") }
end

local english = facts(read("README.md"))
for _, path in ipairs(READMES) do
	local text = read(path)
	for what, value in pairs(facts(text)) do assert(value == english[what], path .. " differs from README.md in its " .. what .. ":\n" .. value) end
	for _, other in ipairs(READMES) do assert(other == path or text:find("](" .. other .. ")", 1, true), path .. " has no link to " .. other) end
end

-- As tools/zips.sh names them
local zips = { ["pd-ime-all.zip"] = true, ["pd-ime-love.zip"] = true }
for _, method in ipairs(PdIme.methods) do zips["pd-ime-" .. method.language:lower() .. ".zip"] = true end

---Everything that a file points to has to exist.
local function check(path)
	local text, folder = read(path), path:match("^.*/") or ""
	for file, anchor in text:gmatch("%]%(([^)#:]*)#?([^):]*)%)") do
		local target = file == "" and path or (folder .. file):gsub("[^/]+/%.%./", "")
		assert(io.open(target), path .. " links to a missing file: " .. file)
		assert(anchor == "" or anchors(target)[anchor], path .. " links to a missing heading: " .. file .. "#" .. anchor)
	end
	for image in text:gmatch('src="([^":]+)"') do assert(io.open(folder .. image), path .. " shows a missing picture: " .. image) end
	for import in text:gmatch('import "([^"]+)"') do assert(io.open(import .. ".lua"), path .. " imports a missing file: " .. import) end
	for zip in text:gmatch("pd%-ime%-[%w-]+%.zip") do assert(zips[zip], path .. " names a missing download: " .. zip) end
end
for _, path in ipairs(READMES) do check(path) end
for _, path in ipairs(DOCS) do check(path) end

local api, code = read("docs/api.md"), read("pd-ime/keyboard.lua")
for option in code:match("%-%-%-@class PdImeConfig\n(.-)\n\n"):gmatch("@field (%w+)") do
	assert(api:find("`" .. option .. "`", 1, true), "docs/api.md lacks the option " .. option)
end
for _, method in ipairs(PdIme.methods) do assert(api:find("| `" .. method.id .. "` |", 1, true), "docs/api.md lacks the input method " .. method.id) end
assert(read("CHANGELOG.md"):find("\n## " .. PdIme.version .. "\n", 1, true), "CHANGELOG.md lacks version " .. PdIme.version)
assert(read("example/source/pdxinfo"):find("\nversion=" .. PdIme.version .. "\n", 1, true), "example/source/pdxinfo lacks version " .. PdIme.version)
