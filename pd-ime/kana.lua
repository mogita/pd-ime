import "pd-ime/keyboard"

local words, kanji = import "pd-ime/data/kanji", {}
PdIme.useTable(kanji, words)

---@param hiragana string
---@return string
local function katakana(hiragana)
	local text = ""
	for _, codepoint in utf8.codes(hiragana) do
		-- Unicode has both in the same order. ー comes later and belongs to both.
		text = text .. utf8.char(codepoint < 0x3097 and codepoint + 0x60 or codepoint)
	end
	return text
end

-- All keys of a frame ask what can follow the same kana, so that is split only once.
local asked, following

---@param kana string
---@return table<string, boolean> following The kana that go on to a longer reading
local function followingOf(kana)
	if kana ~= asked then
		asked, following = kana, {}
		for _, codepoint in utf8.codes(words.next[kana] or "") do following[utf8.char(codepoint)] = true end
	end
	return following
end

---Sorts what a key can become by its first kana, because most of it already fails there.
---@param ends string[]
---@return PdImeEnding[]
function PdIme.endingsOf(ends)
	local all, byFirst = {}, {}
	for _, kana in ipairs(ends) do
		-- Every kana has three bytes.
		local first = kana:sub(1, 3)
		if not byFirst[first] then
			byFirst[first] = { first = first }
			table.insert(all, byFirst[first])
		end
		table.insert(byFirst[first], kana)
	end
	return all
end

---@class PdImeEnding
---@field first string
---@field [number] string

---What all ways of typing Japanese share: kana are text already, and all of them together can also become katakana or one kanji.
---@param method PdImeMethod Its read has to show hiragana
---@param endings fun(typed: string): string?, PdImeEnding[]? The kana so far. If later keys can still change their end, they come without it, and with everything it can become. No kana at a dead end.
function PdIme.useKana(method, endings)
	method.direct, method.common = true, "日人一大本"

	-- The keys that can begin each kana, and whether they can also end there: k only makes っ of kk. Marks begin none.
	local keysFor = {}
	for _, codepoint in utf8.codes(table.concat(method.rows)) do
		local key = utf8.char(codepoint)
		local kana, ends = endings(key)
		for _, ending in ipairs(ends or kana and { { first = kana, kana } } or {}) do
			local whole = false
			for _, rest in ipairs(ending) do whole = whole or rest == ending.first end
			keysFor[ending.first] = keysFor[ending.first] or {}
			keysFor[ending.first][key] = whole
		end
	end

	function method.follow(typed)
		local shown, _, _, least = method.read(typed)
		if least then return nil end
		local keys, doubles = {}, keysFor["っ"]
		-- k makes っ only as kk, so what follows that っ decides, and not whether っ itself follows.
		for kana in pairs(followingOf(shown)["っ"] and followingOf(shown .. "っ") or {}) do
			for key, whole in pairs(keysFor[kana] or {}) do
				if doubles[key] == false then keys[key] = keys[key] or whole end
			end
		end
		for kana in pairs(followingOf(shown)) do
			for key, whole in pairs(keysFor[kana] or {}) do
				if whole or kana ~= "っ" then keys[key] = keys[key] or whole end
			end
		end
		-- These change the last kana instead: a mark, or after n whatever makes な or にゃ of ん.
		for key in (shown == typed and (method.marks or "") or "aiueoyn"):gmatch(utf8.charpattern) do keys[key] = false end
		return keys
	end

	-- Most readings are longer than their kanji, so they go on even when there is no room for the kana.
	function method.leadsTo(typed, shows)
		local kana, ends = endings(typed)
		if not kana then return nil end
		if not ends then return kanji.leadsTo(kana, shows) end
		local follows = followingOf(kana)
		for _, ending in ipairs(ends) do
			for _, rest in ipairs(follows[ending.first] and ending or {}) do
				local character = kanji.leadsTo(kana .. rest, shows)
				if character then return character end
			end
		end
	end

	function method.offer(typed)
		local kana, _, _, least = method.read(typed)
		if least then return "" end
		local other = katakana(kana)
		return kanji.offer(kana), { kana, other ~= kana and other or nil }
	end
end
