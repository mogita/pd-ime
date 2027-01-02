# Installation

pd-ime is made for Playdate games written in Lua and tested with Playdate SDK 3.1. Games made with LÖVE have [their own guide](love.md).

## Download

Every language has its own zip on the [releases page](https://github.com/mogita/pd-ime/releases). Unzip it into your source folder, the one you pass to `pdc`. The files go to `source/pd-ime`, and `pdc` needs no extra flags. It calls the license files "unrecognized" and suggests `-k` to skip them. Don't: they have to ship with your game.

| Language | Zip | Import |
| --- | --- | --- |
| Simplified Chinese | `pd-ime-zh-hans.zip` | `pd-ime/zh-hans-pinyin` and `pd-ime/fonts/zh-hans` |
| Traditional Chinese, zhuyin | `pd-ime-zh-hant.zip` | `pd-ime/zh-hant-zhuyin` and `pd-ime/fonts/zh-hant` |
| Traditional Chinese, pinyin | `pd-ime-zh-hant.zip` | `pd-ime/zh-hant-pinyin` and `pd-ime/fonts/zh-hant` |
| Japanese, kana chart | `pd-ime-ja.zip` | `pd-ime/ja-kana` and `pd-ime/fonts/ja` |
| Japanese, romaji | `pd-ime-ja.zip` | `pd-ime/ja-romaji` and `pd-ime/fonts/ja` |
| Korean | `pd-ime-ko.zip` | `pd-ime/ko-2set` and `pd-ime/fonts/ko` |
| English | `pd-ime-en.zip` | `pd-ime/en` |
| All of them | `pd-ime-all.zip` | Any of the above |

## Several languages

Unzip them into the same folder. They share the keyboard and merge. Take all zips from the same release.

```sh
for language in zh-hans ko; do
	curl -fLO "https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-$language.zip"
	unzip -qo "pd-ime-$language.zip" -d source
done
```

Players see the input methods in the order of your imports.

## Keep your game small

`pdc` ships every file in the source folder, whether you import it or not. Delete what you don't use:

| Your game | Delete from `source/pd-ime` |
| --- | --- |
| Has zhuyin but not pinyin for Traditional Chinese | `zh-hant-pinyin.lua` and `data/pinyin-hant.lua` |
| Has pinyin but not zhuyin for Traditional Chinese | `zh-hant-zhuyin.lua` and `data/zhuyin.lua` |
| Has the kana chart but not romaji for Japanese | `ja-romaji.lua` and `data/romaji.lua` |
| Has romaji but not the kana chart for Japanese | `ja-kana.lua` |
| Uses [its own font](customization.md#fonts) | The `.lua`, `.fnt`, and `.png` of each language in `fonts/` |

Always keep `keyboard.lua`, `interface.lua`, and the three `fonts/interface` files. Every input method needs them. Japanese also needs `kana.lua`.

This lists files that ship without being used. It should print nothing:

```sh
find build/Game.pdx/pd-ime -type f ! -path '*/licenses/*'
```

## Git submodule

Put the repository outside your source folder and tell `pdc` where it is:

```sh
git submodule add https://github.com/mogita/pd-ime libs/pd-ime
pdc -I libs/pd-ime source MyGame.pdx
```

This way only what you import ships, and there is nothing to delete. The licenses don't come along on their own, so copy these files into your source folder:

| File | Needed for |
| --- | --- |
| [`LICENSE`](../LICENSE) | Every game |
| [`licenses/fusion-pixel.txt`](../licenses/fusion-pixel.txt) | Every game |
| [`licenses/pinyin.txt`](../licenses/pinyin.txt) | Simplified Chinese |
| [`licenses/zhuyin.txt`](../licenses/zhuyin.txt) | Traditional Chinese, zhuyin or pinyin |
| [`licenses/kanji.txt`](../licenses/kanji.txt) | Japanese, kana chart or romaji |

With the zips, the right files are already in `pd-ime/licenses` and ship with your game. Leave them there.

## Update

1. Read the [changelog](../CHANGELOG.md) from your version on. `PdIme.version` says which one you have.
2. Delete `source/pd-ime`.
3. Unzip the new version of your languages.
