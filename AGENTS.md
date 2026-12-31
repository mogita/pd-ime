# Guide for AI agents

pd-ime is a keyboard for Playdate games, written in Lua. Part 1 is for putting it into a game. Part 2 is for working on this repository.

## Part 1: put it into a game

1. Place this repository outside the game's source folder, for example in `libs/pd-ime`. The compiler ships everything inside the source folder, used or not.
2. Add `-I libs/pd-ime` to the game's `pdc` command. Imports then start with `pd-ime/`.
3. Import the language and its font in `main.lua`. Import only the languages the game needs.

	| Language | Imports | `language` | Default font | License files |
	| --- | --- | --- | --- | --- |
	| Simplified Chinese | `pd-ime/zh-hans`, `pd-ime/fonts/zh-hans` | `PdIme.zhHans` | `pd-ime/fonts/zh-hans` | `pinyin.txt`, `fusion-pixel.txt` |
	| Traditional Chinese, zhuyin | `pd-ime/zh-hant`, `pd-ime/fonts/zh-hant` | `PdIme.zhHant` | `pd-ime/fonts/zh-hant` | `zhuyin.txt`, `fusion-pixel.txt` |
	| Traditional Chinese, pinyin | `pd-ime/zh-hant-pinyin`, `pd-ime/fonts/zh-hant` | `PdIme.zhHantPinyin` | `pd-ime/fonts/zh-hant` | `zhuyin.txt`, `fusion-pixel.txt` |
	| Korean | `pd-ime/ko`, `pd-ime/fonts/ko` | `PdIme.ko` | `pd-ime/fonts/ko` | `fusion-pixel.txt` |

4. Open the keyboard, then update and draw it every frame. This is a complete `main.lua`:

	```lua
	import "pd-ime/ko"
	import "pd-ime/fonts/ko"

	-- The system font has neither Chinese nor Korean.
	local font = playdate.graphics.font.new("pd-ime/fonts/ko")
	local name = ""
	local keyboard

	local function askName()
		keyboard = PdIme.new({
			language = PdIme.ko,
			title = "이름",
			text = name,
			onDone = function(text)
				name = text or name -- nil when the player cancels
				keyboard = nil
			end,
		})
	end

	function playdate.update()
		if keyboard then
			keyboard:update()
			-- onDone runs inside update, so the keyboard may be gone now.
			if keyboard then
				keyboard:draw()
				return
			end
		elseif playdate.buttonJustPressed(playdate.kButtonA) then
			askName()
		end
		playdate.graphics.clear()
		font:drawText(name, 20, 20)
	end
	```

	The keyboard covers the screen and reads all buttons. Nothing else may read buttons or draw while it is open. The game's drawing settings, such as the draw offset, stay as they are.
5. Copy the license files from `licenses/` into the game's source folder, for example to `source/licenses/`, so they ship with the game. With your own font, `fusion-pixel.txt` is not needed.

`example/source/main.lua` is a small game with three languages.

### Options

| Option | Meaning | Without it |
| --- | --- | --- |
| `language` | Such as `PdIme.zhHans` | Required |
| `onDone(text)` | Runs once at the end. `text` is `nil` when the player cancels. | Required |
| `font` | The game's own font, up to 22 px high | The language's default font, which must be imported |
| `title` | Shown at the top | Empty |
| `text` | Text to start from | Empty |
| `limit` | Longest text, counted by `measure` | What fits on one line |
| `measure(text)` | Returns how much a text counts, such as its bytes or its width | Number of characters |
| `labels` | `page`, `space`, `cancel`, `accept`, `delete`, `hint` | The language's own |
| `drawFrame(title, backLabel)` | Draws the background, the title, and what B does | A plain frame |

To change the font, remove the `pd-ime/fonts/...` import and pass `font`. Nothing else changes: characters the font lacks are not offered.

Pass the same `labels` table every time, not a new one, so the keys are measured only once.

### Check the result

1. The game builds. The output folder must exist: `mkdir -p build && pdc -I libs/pd-ime source build/Game.pdx`
2. Only the chosen language is inside: `LC_ALL=C grep -a -o 'pd-ime/[a-z0-9/-]*' build/Game.pdx/main.pdz | sort -u`
3. Text can be typed. Copy the source folder, give the copy its own `bundleID`, and add this to the end of its `main.lua`. It presses the buttons itself. `keyboard` is the variable from step 4.

	```lua
	local KEYS, PICK = { "ㅎ", "ㅏ", "ㄴ", "ㄱ", "ㅡ", "ㄹ" }, nil -- Korean: 한글
	-- local KEYS, PICK = { "j", "i", "a", "n" }, 5 -- Chinese: the fifth character for jian, 剑

	local pressed
	playdate.buttonJustPressed = function(button) return pressed == button end
	playdate.buttonIsPressed = playdate.buttonJustPressed
	local function tap(button)
		pressed = button
		coroutine.yield()
		pressed = nil
		coroutine.yield()
	end
	-- Puts the cursor on a key, without walking there with the D-pad.
	local function go(label)
		for _, key in ipairs(keyboard.keys) do
			if key.label == label and keyboard.usable[key] then
				keyboard.key, keyboard.pick = key, nil
				return
			end
		end
		error("no key to press: " .. label)
	end
	local function save(name)
		playdate.simulator.writeToFile(playdate.graphics.getDisplayImage(), "/tmp/pd-ime-" .. name .. ".png")
	end

	local steps = coroutine.create(function()
		tap(playdate.kButtonA)
		for _, key in ipairs(KEYS) do
			go(key)
			tap(playdate.kButtonA)
		end
		save("typing")
		if PICK then
			keyboard.pick = PICK
			tap(playdate.kButtonA)
		end
		-- text is finished; shown is the character still being typed
		print("typed", keyboard.text .. keyboard.shown)
		go(keyboard.labels.accept)
		tap(playdate.kButtonA)
		save("done")
		print("done", keyboard == nil)
	end)
	local update = playdate.update
	function playdate.update()
		if coroutine.status(steps) ~= "dead" then
			local ok, message = coroutine.resume(steps)
			if not ok then print("failed", message) end
		end
		update()
	end
	```

4. Run it on macOS without a window coming to the front. `script` is needed, because the Simulator holds back what it prints when the output is a plain file:

	```sh
	script -q -t 0 build/log.txt "$PLAYDATE_SDK_PATH/bin/Playdate Simulator.app/Contents/MacOS/Playdate Simulator" build/Copy.pdx > /dev/null &
	```

	Wait for `done true` in `build/log.txt`, then look at both pictures. The Simulator may ignore a plain `kill`; end only the process you started, with `kill -9`.

## Part 2: work on this repository

| Path | What it is |
| --- | --- |
| `pd-ime/keyboard.lua` | The keyboard: moving, pressing, drawing. Shared by all languages. |
| `pd-ime/<language>.lua` | One language |
| `pd-ime/data/`, `pd-ime/fonts/` | Made by `tools/`; do not edit by hand |
| `tests/` | Plain Lua with a stand-in for the Playdate SDK |

### Add a language

1. Create `pd-ime/<tag>.lua`, named after the lowercase language tag, such as `ja`. Import `pd-ime/keyboard` first, then set `PdIme.<name>` to a table with `id`, `sample`, `rows`, and `labels`. The `id` is the name of the font, usually the tag as well. The types are described at the top of `pd-ime/keyboard.lua`.
2. Answer three questions. `typed` holds the keys pressed since the last finished character.

	| Function | Question | Returns |
	| --- | --- | --- |
	| `read(typed)` | How does it look so far? | The text to show. When part of it is final, also that text and the keys left over. |
	| `leadsTo(typed, shows)` | What can these keys still become? | The first character for which `shows(character)` is true, or `nil` at a dead end. A key that leads nowhere cannot be pressed. |
	| `offer(typed)` | Which characters can be picked? | All of them as one text, common ones first. The keyboard leaves out what the font lacks. |

	A language with nothing to pick needs only `read`. `shows` asks the font, which is slow, so stop at the first character.

3. Pick the closer example:
	- **Look characters up in a table**, like Chinese: call `PdIme.useTable(language, table)`. It answers all three questions.
	- **Join letters by rules**, like Korean: write `read` and set `direct = true`, which means that what is being typed is text already.
4. Add the characters to `CHARACTERS` in `tools/fonts.py`, run `make fonts`, and add `pd-ime/fonts/<id>.lua` like the others. Include what is on the keys and in the labels.
5. If the language needs a table, make it with a script in `tools/` from a fixed version of its source, like `tools/pinyin.py`. `write_table` in `tools/sources.py` writes it in the form that `PdIme.useTable` reads. Put the source's license into `licenses/`. Only use data that games may ship, which rules out GPL and LGPL.
6. Add the language to `tests/run.lua` with a `tests/<tag>_test.lua`. It must prove that every character of the font can be typed with the D-pad and A alone. For a table, `typing.proveTable` does that.
7. Add the language to the tables in `README.md` and in this file.

### Rules

- The D-pad, A, and B must be enough for everything. The crank is a bonus.
- One frame has 33 ms on the device. Measuring text is the slow part, so measure once and keep the result.
- Code in `pd-ime/` avoids `//` and bit operators, because some games also run it on LuaJIT.
- Never call `font:getGlyph` with a character the font may lack. It crashes the Simulator.

### Check your work

```sh
make test       # Lua 5.4; LUA=lua5.4 picks another command
make packages   # Lua 5.4 and Playdate SDK; each language must ship alone, with its font
make example    # builds the example game
```
