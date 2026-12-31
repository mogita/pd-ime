# pd-ime

Input methods for Playdate. Players type Chinese or Korean with the D-pad, A, and B, and switch between languages at any time. The crank makes it faster.

| Simplified Chinese | Traditional Chinese | Korean | All methods in a game |
| --- | --- | --- | --- |
| ![Typing jian and picking a character](docs/chinese.png) | ![Typing ㄐㄧㄢ and picking a character](docs/zhuyin.png) | ![Typing a Korean word](docs/korean.png) | ![The list of input methods](docs/methods.png) |

- **Only what you import ships.** A game with Korean carries nothing of Chinese.
- **One list for all methods.** It fills itself with what you import, in the language of your game.
- **Comes with fonts.** Use your own with one option. Characters your font lacks are never offered.
- **One layout for every game.** It fits any screen from 400 by 240 up. Bring your own font and frame, and everything keeps its place.
- **Every method is one small file.** Adding one does not touch the keyboard.

| Method | Import | Typing | Adds to your game |
| --- | --- | --- | --- |
| Simplified Chinese | `pd-ime/zh-hans-pinyin` | Full pinyin | 166 KB with the font, 51 KB without |
| Traditional Chinese | `pd-ime/zh-hant-zhuyin` | Zhuyin (注音), tones optional | 254 KB with the font, 84 KB without |
| Traditional Chinese | `pd-ime/zh-hant-pinyin` | Full pinyin | 232 KB with the font, 62 KB without |
| Korean | `pd-ime/ko-2set` | Two-set keyboard (두벌식) | 93 KB with the font, 27 KB without |
| English | `pd-ime/en` | Letters | 26 KB |

All five together add 498 KB with their fonts. Japanese is planned.

## Use it

Unzip your language into your game's source folder. There is nothing to set up, and `pdc` needs no flag.

```sh
curl -LO https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-zh-hans.zip
unzip pd-ime-zh-hans.zip -d source
```

| Language | Download |
| --- | --- |
| Simplified Chinese | [pd-ime-zh-hans.zip](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-zh-hans.zip) |
| Traditional Chinese, zhuyin and pinyin | [pd-ime-zh-hant.zip](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-zh-hant.zip) |
| Korean | [pd-ime-ko.zip](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-ko.zip) |
| English | [pd-ime-en.zip](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-en.zip) |
| All of them | [pd-ime-all.zip](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-all.zip) |

For another mix, see [Pick your languages](#pick-your-languages). Then open the keyboard:

```lua
import "pd-ime/zh-hans-pinyin"
import "pd-ime/fonts/zh-hans"

local keyboard

local function askName()
	keyboard = PdIme.new({
		title = "名字",
		onDone = function(text) -- nil when the player cancels
			keyboard = nil
			print(text)
		end,
	})
end

function playdate.update()
	if playdate.buttonJustPressed(playdate.kButtonA) and not keyboard then
		askName()
	elseif keyboard then
		keyboard:update()
		if keyboard then keyboard:draw() end
	end
end
```

To try the keyboard first, open the example game with every method, [pd-ime-example.pdx.zip](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-example.pdx.zip), in the Simulator or on your Playdate. All options are in [AGENTS.md](AGENTS.md#options).

## Pick your languages

Everything inside the source folder ships with your game, imported or not. So keep only what you import:

- **Some languages:** unzip each of them into the same source folder. They share the keyboard and merge.

	```sh
	unzip -o pd-ime-zh-hans.zip -d source
	unzip -o pd-ime-ko.zip -d source
	```

- **One method of a language:** delete the files of the other. For zhuyin without pinyin, delete `pd-ime/zh-hant-pinyin.lua` and `pd-ime/data/pinyin-hant.lua`.
- **Your own font:** delete the fonts you do not import, but keep `pd-ime/fonts/interface`. See [Your own font](#your-own-font).
- **A git submodule:** put the repository outside the source folder and name it to the compiler. Then only what you import ships, with nothing to delete, but copy the [license files](#license) yourself.

	```sh
	git submodule add https://github.com/mogita/pd-ime libs/pd-ime
	pdc -I libs/pd-ime source MyGame.pdx
	```

To update, delete `source/pd-ime` and unzip the new version of all your languages. [CHANGELOG.md](CHANGELOG.md) says what changed. `PdIme.version` tells which one a game has.

## Several languages

Import more methods, and the first key in the bottom row opens the list of them. Tell the keyboard which language your game is in, and remember what the player chose:

```lua
PdIme.setInterface("en") -- or zh-Hans, zh-Hant, ja, ko; at any time, even while the keyboard is open

keyboard = PdIme.new({
	method = savedMethod, -- without it, the first one for the language of your game
	onSwitch = function(id) savedMethod = id end,
	onDone = done,
})
```

One name can mix languages, such as 李한. Each default font has only its own language, so draw such a name with `PdIme.drawText(name, x, y)` or with a font of your own that has them all.

## Your own font

Leave out the `pd-ime/fonts/...` lines and pass your font:

```lua
PdIme.new({ font = playdate.graphics.font.new("fonts/my-font"), onDone = done })
```

Also delete the files of those fonts from `source/pd-ime/fonts`, or they ship unused. Keep the three files of `interface`.

Fonts up to 22 px high fit the keys. Words that are too wide for their place show in a small default font, if it has every letter. Languages your font lacks are not in the list, and the keyboard never starts with one. Korean needs a font with all 11,172 syllables, because a syllable passes through others while it is typed. Zhuyin needs the letters ㄅ to ㄩ and the marks ˊ ˇ ˋ ˙.

## Contribute

[AGENTS.md](AGENTS.md) explains how to add an input method, for people and AI agents alike.

## License

The code is under the [MIT license](LICENSE). The data and fonts keep their own licenses. Each download has the right files in `pd-ime/licenses`, and they ship with your game by themselves, so leave them there. With a git submodule, copy these into your source folder:

- [LICENSE](LICENSE) always
- [licenses/pinyin.txt](licenses/pinyin.txt) with Simplified Chinese
- [licenses/zhuyin.txt](licenses/zhuyin.txt) with Traditional Chinese, zhuyin or pinyin
- [licenses/fusion-pixel.txt](licenses/fusion-pixel.txt) always, because the list of methods brings a small font

Playdate is a trademark of Panic. This project is not made or endorsed by Panic.
