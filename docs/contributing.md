# Contributing

Bug reports, new input methods, and better translations are all welcome. If you type one of these languages every day, your opinion on how it feels is worth a lot.

- [Find your way around](#find-your-way-around)
- [Add an input method](#add-an-input-method)
- [Add an interface language](#add-an-interface-language)
- [Rules](#rules)
- [Translations of the README](#translations-of-the-readme)
- [Make a release](#make-a-release)

## Find your way around

| Path | What it is |
| --- | --- |
| `pd-ime/keyboard.lua` | The keyboard: layout, moving, pressing, the list, drawing. All input methods share it. |
| `pd-ime/interface.lua` | The keyboard's own words in each language |
| `pd-ime/<id>.lua` | One input method |
| `pd-ime/kana.lua` | What both Japanese input methods share |
| `pd-ime/love.lua` | Stands in for the Playdate SDK in games made with LÖVE |
| `pd-ime/data/`, `pd-ime/fonts/` | Made by the scripts in `tools/`, so don't edit them by hand |
| `tests/` | Plain Lua, with a stand-in for the Playdate SDK |
| `example/` | A small game with every input method |

```sh
make test       # needs Lua 5.4; LUA=lua5.4 picks another command
make packages   # also needs the Playdate SDK; checks that each input method ships alone
make zips       # packs the downloads and tries each in an empty game
make love       # needs LÖVE 11; plays the example from docs/love.md
make run        # opens the example in the Simulator, on macOS
```

## Add an input method

An input method is one small file. The keyboard itself doesn't change.

1. Create `pd-ime/<id>.lua`. The id is the lowercase language tag, plus the usual name for the way of typing if there is more than one, such as `ja-kana`.
2. Import `pd-ime/keyboard`, then hand a table to `PdIme.addMethod`. `PdImeMethod` in `pd-ime/keyboard.lua` describes its fields. Keep each on one line, because `tools/fonts.py` reads them.
3. Give it a `name` in its own language, and `names` and `hints` in every language of `pd-ime/interface.lua`.
4. Answer three questions. `typed` holds the keys pressed since the last finished character.

	| Function | Question | Returns |
	| --- | --- | --- |
	| `read(typed)` | How does it look so far? | The text to show. If part of it is final, also that part and the keys left over. If it ends in letters that are no text yet, like the k on the way to か, the shortest text they can become comes fourth, and until then it can't be accepted. `nil` at a dead end. |
	| `leadsTo(typed, shows)` | What can these keys still become? | The first character for which `shows(character)` is true, or `nil` at a dead end. A key that leads nowhere can't be pressed. |
	| `offer(typed)` | Which characters can be picked? | All of them as one text, common ones first. The keyboard leaves out what the font lacks. Longer texts go into a second, optional list and come first. |

	`shows` asks the font, which is slow, so stop at the first character. It may also pause until the next frame, so don't call it inside `string.gsub` or `table.sort`.

	Start from the closest example:
	- **Look characters up in a table**, like Chinese. `PdIme.useTable(method, table)` answers all three questions.
	- **Join letters by rules**, like Korean. Write `read` and set `direct = true`, because what is being typed is text already.
	- **Do both**, like Japanese in `pd-ime/kana.lua`. What is being typed is text already, but the player can still pick something else for it. With `leadsTo` and `common`, it may grow longer than the room that is left, as long as it can still become something that fits.
	- **Plain letters**, like English. Leave out `rows` and all three functions.
5. Add its characters to `CHARACTERS` in `tools/fonts.py`, including those on the keys. Run `make fonts` and add `pd-ime/fonts/<font>.lua` like the others. Input methods with the same characters share a font.
6. If it needs a table, make it with a script in `tools/` from a fixed version of its source, like `tools/pinyin.py`. Put the license of the source into `licenses/`. Games ship this data, so GPL and LGPL are out.
7. Add a test to `tests/run.lua` which proves that every character of the font can be typed with the D-pad and A alone. For a table, `typing.proveTable` does that.
8. Add it to the example, and to the tables in the README, its translations, [installation.md](installation.md#download), and [api.md](api.md#pdimemethods).

## Add an interface language

Add its words to `pd-ime/interface.lua`, and `names` and `hints` to every input method. Then run `make fonts`.

## Rules

- The D-pad, A, and B are enough for everything. The crank is a bonus.
- A frame has 33 ms on the device. Measuring text is the slow part, so measure once and keep the result.
- No `//` and no bit operators in `pd-ime/`, because LÖVE runs on LuaJIT.
- If the keyboard needs another function of the Playdate SDK, `pd-ime/love.lua` needs it too, and has to draw the same pixels.
- `layoutFor` in `pd-ime/keyboard.lua` works out every place from the size of the screen. Don't write positions anywhere else.
- Don't use `%l`, `%a`, or `%w` on text. Playdate also counts bytes of other scripts as letters, so write `[a-z]`.
- Never call `font:getGlyph` with a character the font may lack. It crashes the Simulator.

## Translations of the README

`README.md` is the original. The others say the same things, in the way a developer would write them in that language, so please don't translate word for word. `make test` checks that code, links, and sizes match.

For a new one, add `README.<language tag>.md`, link to it at the top of the others, and add its name to `tests/docs_test.lua`. Everything in `docs/` is in English only.

## Make a release

1. Set `PdIme.version` in `pd-ime/keyboard.lua`, and the same version and a higher build number in `example/source/pdxinfo`. In `CHANGELOG.md`, turn `## Unreleased` into `## <version>`. If games have to change something, say what. Until 1.0.0, renaming or removing something needs a new minor version. After that, a new major version.
2. Run `make zips`. A new language gets its own zip without changes to the script.
3. When that is merged, tag the commit on `main` with `v` and the version, and push the tag. GitHub runs all tests again and publishes the zips, the example, and the changelog section. If a test fails, it publishes nothing.
