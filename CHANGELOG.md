# Changelog

Versions follow [Semantic Versioning](https://semver.org). Before 1.0.0, a new minor version such as 0.2.0 may rename things. Each entry then says what a game has to change.

## Unreleased

A game that used 0.3.0 has nothing to change.

- **LÖVE:** games made with LÖVE 11 can use pd-ime with a gamepad. They need one extra file, in `pd-ime-love.zip`. Downloads for Playdate games stay as they are. See [docs/love.md](docs/love.md).

## 0.3.0

A game that used 0.2.0 has nothing to change.

- **Cursor in the text:** up from the top row of keys leads into the text. Left, right, and the crank move the blinking cursor there, and B deletes the character before it. Down or A goes back to the keys, and typing goes on at the cursor.
- **Spaces:** the text your game gets never starts with a space. When players delete the first word, the space behind it stays for the next one.
- **Opening:** in a game that draws the keyboard in the same frame that opens it, the keys follow one frame later. That keeps the frame under 33 ms on the Playdate.
- With text on the line, going up from the top row to the bottom row takes one more press.

## 0.2.0

A game that used 0.1.0 has nothing to change.

- **Japanese:** a kana chart (`ja-kana`) and romaji (`ja-romaji`). What players type stays in hiragana, or becomes katakana or a kanji. Kanji come one at a time, common ones first.
- **Font:** hiragana, katakana, and more than 6,400 kanji.

## 0.1.0

The first release, tested with Playdate SDK 3.1.

- **Input methods:** Simplified Chinese in pinyin, Traditional Chinese in zhuyin or pinyin, Korean on the two-set keyboard, and English.
- **Switching:** one list of all imported methods, which players can open at any time.
- **Interface:** the keyboard's own words in English, Simplified and Traditional Chinese, Japanese, and Korean.
- **Fonts:** a default font for each language, or the game's own.
- **Lengths:** `minLength` and `maxLength`, counted in characters or by the game's own rule.
