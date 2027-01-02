<h1 align="center"><img src="docs/images/hero.gif" width="100%" alt="pd-ime: typing the word dragon in English and clearing it with B, typing it again as 龙 in pinyin, 龍 in zhuyin, and 竜 in kana with the crank, then moving the cursor to the front and adding 용 in Korean"></h1>

English | [简体中文](README.zh-Hans.md) | [繁體中文](README.zh-Hant.md) | [日本語](README.ja.md) | [한국어](README.ko.md)

Chinese, Japanese, and Korean text input for Playdate games written in Lua. Fonts included, ready to drop in.

Players type with the D-pad, A, and B, and can mix several languages in one name.

## Features

- **Drop-in**: unzip, import, open. No setup and no extra `pdc` flags.
- **Switch while typing**: players choose from a list of the languages your game ships, and keep what they have typed.
- **Familiar keys**: QWERTY for pinyin, romaji, and English, the standard layouts for zhuyin and Korean, and a kana chart.
- **Ship only what you need**: All languages together add 749 KB, fonts included.
- **Smooth**: holds 30 fps on a real Playdate.
- **Make it yours**: use your own font, frame, and wording, and set the text length.
- **Responsive**: designed for 400 × 240, and adapts to larger windows.
- **Runs in LÖVE too**: players type with a gamepad in [LÖVE games](docs/love.md), and the experience is the same across platforms.

## Supported languages

| Language | Typing | Size in your game | Download |
| --- | --- | --- | --- |
| Simplified Chinese | Pinyin | 202 KB | [pd-ime-zh-hans.zip](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-zh-hans.zip) |
| Traditional Chinese | Zhuyin (Bopomofo) and pinyin | 316 KB | [pd-ime-zh-hant.zip](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-zh-hant.zip) |
| Japanese | Kana chart and romaji | 263 KB | [pd-ime-ja.zip](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-ja.zip) |
| Korean | Two-set keyboard | 117 KB | [pd-ime-ko.zip](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-ko.zip) |
| English | Letters | 50 KB | [pd-ime-en.zip](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-en.zip) |
| **All of them** | | 749 KB | [pd-ime-all.zip](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-all.zip) |

The keyboard's own words come in English, Simplified and Traditional Chinese, Japanese, and Korean. Japanese input offers katakana and single kanji, but no whole words yet.

## Screenshots

| Pinyin | Zhuyin |
| --- | --- |
| ![Pinyin](docs/images/pinyin.png) | ![Zhuyin](docs/images/zhuyin.png) |
| **Kana** | **Romaji** |
| ![Kana](docs/images/kana.png) | ![Romaji](docs/images/romaji.png) |
| **Korean** | **List of input methods** |
| ![Korean](docs/images/korean.png) | ![List of input methods](docs/images/methods.png) |

## Quick start

1. Unzip your language into the source folder of your game:

	```sh
	curl -LO https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-zh-hans.zip
	unzip pd-ime-zh-hans.zip -d source
	```

2. Open the keyboard when the player presses A, and show the name afterwards:

	```lua
	import "pd-ime/zh-hans-pinyin"
	import "pd-ime/fonts/zh-hans"

	local name, keyboard = "", nil

	function playdate.update()
		if keyboard then
			keyboard:update()
		elseif playdate.buttonJustPressed(playdate.kButtonA) then
			keyboard = PdIme.new({
				title = "名字",
				onDone = function(text)
					name = text or name -- text is nil if the player cancels
					keyboard = nil
				end,
			})
		end

		if keyboard then
			keyboard:draw()
		else
			playdate.graphics.clear()
			PdIme.drawText(name, 20, 20)
		end
	end
	```

Want to try it first? Run the [example game](https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-example.pdx.zip) in the Simulator or on your Playdate. It has every language.

## Documentation

- [Installation](docs/installation.md): several languages, smaller builds, git submodule, updates
- [API reference](docs/api.md): every option and function
- [Customization](docs/customization.md): input methods, wording, fonts, frame, text length
- [Testing](docs/testing.md): check the keyboard in your game with a script
- [Contributing](docs/contributing.md): add an input method or a language
- [AGENTS.md](AGENTS.md): for AI coding agents

## License

[MIT](LICENSE). The data and fonts come from other projects and keep [their own licenses](licenses). Every download includes them, and they ship with your game.

Playdate is a trademark of Panic. pd-ime is not made or endorsed by Panic.
