# Changelog

Versions follow [Semantic Versioning](https://semver.org). Before 1.0.0, a new minor version such as 0.2.0 may rename things. Each entry then says what a game has to change.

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
