# pd-ime

Input methods for Playdate. Players type Chinese or Korean with the D-pad, A, and B. The crank makes it faster.

| Simplified Chinese | Traditional Chinese | Korean |
| --- | --- | --- |
| ![Typing jian and picking a character](docs/chinese.png) | ![Typing ㄐㄧㄢ and picking a character](docs/zhuyin.png) | ![Typing a Korean word](docs/korean.png) |

- **Only what you import ships.** A game with Korean carries nothing of Chinese.
- **Comes with fonts.** Use your own with one option. Characters your font lacks are never offered.
- **Every language is one small file.** Adding one does not touch the keyboard.

| Language | Import | Typing | Adds to your game |
| --- | --- | --- | --- |
| Simplified Chinese | `pd-ime/zh-hans` | Full pinyin | 155 KB with the font, 41 KB without |
| Traditional Chinese | `pd-ime/zh-hant` | Zhuyin (注音), tones optional | 244 KB with the font, 70 KB without |
| Traditional Chinese | `pd-ime/zh-hant-pinyin` | Full pinyin | 222 KB with the font, 48 KB without |
| Korean | `pd-ime/ko` | Two-set keyboard (두벌식) | 83 KB with the font, 17 KB without |

Japanese is planned.

For Traditional Chinese, `zh-hant` is the usual choice, because Taiwan learns zhuyin at school. A game can also import both, which share one font, and let the player pick.

## Use it

Put this repository next to your game's source folder, not inside it. Everything inside the source folder ships.

```sh
git submodule add https://github.com/mogita/pd-ime libs/pd-ime
pdc -I libs/pd-ime source MyGame.pdx
```

```lua
import "pd-ime/zh-hans"
import "pd-ime/fonts/zh-hans"

local keyboard

local function askName()
	keyboard = PdIme.new({
		language = PdIme.zhHans,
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

`make run` opens a small example game. All options are in [AGENTS.md](AGENTS.md#options).

## Your own font

Leave out the `pd-ime/fonts/...` line and pass your font:

```lua
PdIme.new({ language = PdIme.zhHans, font = playdate.graphics.font.new("fonts/my-font"), onDone = done })
```

Fonts up to 22 px high fit the keys. Korean needs a font with all 11,172 syllables, because a syllable passes through others while it is typed. Zhuyin needs the letters ㄅ to ㄩ and the marks ˊ ˇ ˋ ˙.

## Contribute

[AGENTS.md](AGENTS.md) explains how to add a language, for people and AI agents alike.

## License

The code is under the [MIT license](LICENSE). The data and fonts keep their own licenses. Ship these files with your game:

- [licenses/pinyin.txt](licenses/pinyin.txt) with Simplified Chinese
- [licenses/zhuyin.txt](licenses/zhuyin.txt) with Traditional Chinese, zhuyin or pinyin
- [licenses/fusion-pixel.txt](licenses/fusion-pixel.txt) with any font from `pd-ime/fonts`

Playdate is a trademark of Panic. This project is not made or endorsed by Panic.
