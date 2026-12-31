# Guide for AI agents

pd-ime is a keyboard for Playdate games, written in Lua. Part 1 is for putting it into a game. Part 2 is for working on this repository.

## Part 1: put it into a game

1. Unzip the languages of the game into its source folder. Each zip holds one folder, `pd-ime`, and several zips merge into it. Use zips of the same release.

	```sh
	for language in zh-hans ko; do # any of zh-hans, zh-hant, ko, en; or only: all
		curl -fLO "https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-$language.zip"
		unzip -qo "pd-ime-$language.zip" -d source
	done
	```

2. Import the input methods and their fonts in `main.lua`. The order of the imports is the order of the list that players see.

	| Method | Zip | Imports | `id` |
	| --- | --- | --- | --- |
	| Simplified Chinese, pinyin | `zh-hans` | `pd-ime/zh-hans-pinyin`, `pd-ime/fonts/zh-hans` | `zh-hans-pinyin` |
	| Traditional Chinese, zhuyin | `zh-hant` | `pd-ime/zh-hant-zhuyin`, `pd-ime/fonts/zh-hant` | `zh-hant-zhuyin` |
	| Traditional Chinese, pinyin | `zh-hant` | `pd-ime/zh-hant-pinyin`, `pd-ime/fonts/zh-hant` | `zh-hant-pinyin` |
	| Korean, two-set | `ko` | `pd-ime/ko-2set`, `pd-ime/fonts/ko` | `ko-2set` |
	| English | `en` | `pd-ime/en` | `en` |

3. Delete what the game does not import, because the compiler ships everything inside the source folder, used or not. See [Only what the game needs](#only-what-the-game-needs).
4. Open the keyboard, then update and draw it every frame. This is a complete `main.lua`:

	```lua
	import "pd-ime/ko-2set"
	import "pd-ime/fonts/ko"

	-- The system font has neither Chinese nor Korean.
	local font = playdate.graphics.font.new("pd-ime/fonts/ko")
	local name = ""
	local keyboard

	local function askName()
		keyboard = PdIme.new({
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
5. In a game with several languages, call `PdIme.setInterface` with the language of the game, at the start and whenever the player changes it. See [Several languages](#several-languages).
6. Leave `pd-ime/licenses` in the source folder. The compiler puts it into the game, which the licenses of the data and fonts ask for.

`example/source/main.lua` is a small game with every method.

### Only what the game needs

| The game | In `source/pd-ime` |
| --- | --- |
| Has some of the languages | Unzip only those. Do not start from `all`. |
| Has zhuyin without pinyin | Delete `zh-hant-pinyin.lua` and `data/pinyin-hant.lua` |
| Has Traditional Chinese pinyin without zhuyin | Delete `zh-hant-zhuyin.lua` and `data/zhuyin.lua` |
| Passes its own `font` | Delete the `.lua`, `.fnt`, and `.png` of each language in `fonts/`. Keep `fonts/interface` with all three. |

Never delete `keyboard.lua`, `interface.lua`, or `fonts/interface.*`: every method needs them.

**With a git submodule instead of zips:** put this repository outside the source folder, for example in `libs/pd-ime`, and add `-I libs/pd-ime` to the game's `pdc` command. The imports stay the same, and only what is imported ships. Copy `LICENSE` and the matching files from `licenses/` into the source folder: `fusion-pixel.txt` always, `pinyin.txt` with Simplified Chinese, `zhuyin.txt` with Traditional Chinese.

**To update:** read [CHANGELOG.md](CHANGELOG.md) from the version in `PdIme.version` on, delete `source/pd-ime`, and do steps 1 to 3 again.

### Several languages

- **The list:** with more than one method, the first key in the bottom row opens a list of them. The text typed so far stays. With one method there is no list.
- **Two languages at work:** the interface language is what the keyboard says itself, such as Cancel and the names in the list. The method is what the player types. Someone who plays in English can type Korean.
- **`PdIme.setInterface(language)`** sets the interface language, at any time, also while the keyboard is open. Without a call, the words follow the method.
- **Language tags** are BCP 47 and name the script, not the region: `en`, `zh-Hans`, `zh-Hant`, `ja`, and `ko`. The keyboard only cares about characters, so map the regions of your game yourself, such as `zh-TW` to `zh-Hant`. Any other tag gets English words.
- **Which method comes first:** the one in `method`, else the first import for the interface language, else the first import. Save the `id` that `onSwitch` gives and pass it as `method` next time. An `id` that the game no longer has, or whose language your own font lacks, is no error: the next one in this order comes first.
- **Your own words:** change `PdIme.interfaces.en.accept` before you open the keyboard, or add a language with `PdIme.interfaces.vi = { title = ..., back = ..., space = ..., cancel = ..., accept = ..., delete = ... }`. Missing words stay English. Names in the list come from `PdIme.methods["ko-2set"].names.vi`. Letters that the small default font lacks need your own `font`.
- **Showing the text later:** a name may mix languages, such as 李한, and each default font has only its own. `PdIme.drawText(text, x, y)` draws each character in a default font that has it, and returns the width. With your own font for all languages, draw it as usual.

### Options

| Option | Meaning | Without it |
| --- | --- | --- |
| `onDone(text)` | Runs once at the end. `text` is `nil` when the player cancels. | Required |
| `method` | The `id` of the method to start with | The first one for the interface language |
| `methods` | The `id`s for the list, in order | All imported methods |
| `onSwitch(id)` | Runs when the player switches to another method | Nothing |
| `font` | The game's own font, up to 22 px high | The default fonts, which must be imported |
| `title` | Shown at the top | Empty |
| `text` | Text to start from | Empty |
| `minLength` | Shortest text that OK accepts, counted by `measure`. `0` also accepts no text. | 1 |
| `maxLength` | Longest text, counted by `measure` | What fits on one line |
| `measure(text)` | Returns how much a text counts, such as its bytes or its width | Number of characters, not bytes: 剑, 한, and a count 1 each |
| `drawFrame(x, y, width, height)` | Draws the background and a frame around this box. The keyboard draws everything inside, also the title and what B does, so the layout is the same in every game. | A plain frame |
| `width`, `height` | Size of the screen, at least 400 by 240. A larger one gets wider keys and more rows of characters. | 400 by 240 |

The keyboard never uses the font of the game on its own. With the default fonts, it offers every character they have, so draw the text later with `PdIme.drawText` or in a font that has them all.

To change the font, remove the `pd-ime/fonts/...` imports and pass `font`. Nothing else changes: characters the font lacks are not offered, and methods whose language it lacks are not in the list. The bottom row or the names in the list show in the small default font if one of their words is too wide in yours and that font has every letter. If it lacks one, your font stays, so keep your own words for the bottom row within 43 px.

### Check the result

1. The game builds. The output folder must exist: `mkdir -p build && pdc source build/Game.pdx`
2. Only the chosen methods are inside, next to `keyboard`, `interface`, and `fonts/interface`: `LC_ALL=C grep -a -o 'pd-ime/[a-z0-9/-]*' build/Game.pdx/main.pdz | sort -u`. Nothing ships unused: `find build/Game.pdx/pd-ime -type f ! -path '*/licenses/*'` prints no file. The empty folders `data` and `fonts` may stay. With a git submodule, `pd-ime` is not there at all.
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
		go(keyboard.words.accept)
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
	script -q -t 0 build/log.txt "$PLAYDATE_SDK_PATH/bin/Playdate Simulator.app/Contents/MacOS/Playdate Simulator" build/Copy.pdx < /dev/null > /dev/null &
	```

	Wait for a line with `done` in `build/log.txt`, then look at both pictures. The Simulator may ignore a plain `kill`; end only the process you started, with `kill -9`.

## Part 2: work on this repository

| Path | What it is |
| --- | --- |
| `pd-ime/keyboard.lua` | The keyboard: layout, moving, pressing, the list, drawing. Shared by all methods. |
| `pd-ime/interface.lua` | The keyboard's own words in each interface language |
| `pd-ime/<method>.lua` | One input method |
| `pd-ime/data/`, `pd-ime/fonts/` | Made by `tools/`; do not edit by hand |
| `tests/` | Plain Lua with a stand-in for the Playdate SDK |

### Add an input method

1. Create `pd-ime/<id>.lua`. The `id` is the lowercase language tag, with the way of typing if there is more than one, such as `ja-kana`. Use the usual name for the way of typing. Unicode has codes for input methods, but only for pinyin, Wubi, and handwriting. Import `pd-ime/keyboard` first, then hand a table to `PdIme.addMethod`. The fields are described at `PdImeMethod` in `pd-ime/keyboard.lua`. Write each on one line, because `tools/fonts.py` reads them.
2. Give it its `name` in its own language, and `names` and `hints` in every language of `pd-ime/interface.lua`.
3. Answer three questions. `typed` holds the keys pressed since the last finished character.

	| Function | Question | Returns |
	| --- | --- | --- |
	| `read(typed)` | How does it look so far? | The text to show. When part of it is final, also that text and the keys left over. |
	| `leadsTo(typed, shows)` | What can these keys still become? | The first character for which `shows(character)` is true, or `nil` at a dead end. A key that leads nowhere cannot be pressed. |
	| `offer(typed)` | Which characters can be picked? | All of them as one text, common ones first. The keyboard leaves out what the font lacks. |

	A method with nothing to pick needs only `read`, and one that types plain letters needs none of them. `shows` asks the font, which is slow, so stop at the first character.

4. Pick the closest example:
	- **Look characters up in a table**, like Chinese: call `PdIme.useTable(method, table)`. It answers all three questions.
	- **Join letters by rules**, like Korean: write `read` and set `direct = true`, which means that what is being typed is text already.
	- **Letters on abc and ABC**, like English: leave out `rows`.
5. Add the characters to `CHARACTERS` in `tools/fonts.py`, run `make fonts`, and add `pd-ime/fonts/<font>.lua` like the others. Include what is on the keys. Methods with the same characters share a font. `make fonts` also puts the new names into the small font for the list.
6. If the method needs a table, make it with a script in `tools/` from a fixed version of its source, like `tools/pinyin.py`. `write_table` in `tools/sources.py` writes it in the form that `PdIme.useTable` reads. Put the source's license into `licenses/`. Only use data that games may ship, which rules out GPL and LGPL.
7. Add the method to `tests/run.lua` with a test of its own. It must prove that every character of the font can be typed with the D-pad and A alone. For a table, `typing.proveTable` does that. `tests/methods_test.lua` checks its names, hints, and key.
8. Add the method to the example and to the tables in `README.md` and in this file.

To add an interface language, add its words to `pd-ime/interface.lua`, and `names` and `hints` to every method. Then run `make fonts`.

### Make a release

1. Set `PdIme.version` in `pd-ime/keyboard.lua` and add a `## <version>` section to `CHANGELOG.md`. If a game has to change something, say what. Renaming or removing anything in part 1 needs a new minor version before 1.0.0, and a new major version after.
2. Run `make zips`. It packs the downloads and tries each in an empty game. The method files say what belongs into which zip, so a new language gets its own without changes in `tools/zips.sh`. Add it to the tables in `README.md` and in part 1.
3. When that is merged, tag the commit on `main` with `v` and the version, and push the tag. GitHub runs all tests again and publishes the zips, the example game, and the section from `CHANGELOG.md`. It publishes nothing if a test fails or the tag and `PdIme.version` differ.

### Rules

- The D-pad, A, and B must be enough for everything. The crank is a bonus.
- One frame has 33 ms on the device. Measuring text is the slow part, so measure once and keep the result.
- Code in `pd-ime/` avoids `//` and bit operators, because some games also run it on LuaJIT.
- Places on the screen come from `layoutFor` in `pd-ime/keyboard.lua`, which works them out from the size of the screen. Put no fixed places anywhere else.
- Never call `font:getGlyph` with a character the font may lack. It crashes the Simulator.

### Check your work

```sh
make test       # Lua 5.4; LUA=lua5.4 picks another command
make packages   # Lua 5.4 and Playdate SDK; each method must ship alone, with its font
make zips       # the same; packs the downloads and tries each in an empty game
make example    # builds the example game
```
