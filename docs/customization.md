# Customization

- [Languages and input methods](#languages-and-input-methods)
- [The keyboard's own words](#the-keyboards-own-words)
- [Fonts](#fonts)
- [Frame](#frame)
- [Screen size](#screen-size)
- [Text length](#text-length)

## Languages and input methods

Import more than one input method, and the first key in the bottom row opens a list of them. Players can switch at any time and keep what they have typed. With a single input method, there is no list.

Remember what the player chose, and start with it next time:

```lua
keyboard = PdIme.new({
	method = settings.inputMethod,
	onSwitch = function(id) settings.inputMethod = id end,
	onDone = done,
})
```

Without `method`, the keyboard starts with the first import for the interface language, or else with the first import. An old id that your game no longer has does no harm.

To offer only some of the imported ones, list them:

```lua
PdIme.new({ methods = { "zh-hant-zhuyin", "zh-hant-pinyin" }, onDone = done })
```

## The keyboard's own words

Tell the keyboard which language your game is in. Players can still type in any other:

```lua
PdIme.setInterface("zh-Hant")
```

The tags follow BCP 47 and name a script, not a region. If your game knows regions, translate them yourself, for example `zh-CN` to `zh-Hans`, and `zh-TW` to `zh-Hant`.

Change a word before you open the keyboard:

```lua
PdIme.interfaces.en.accept = "Save"
```

Or add a language. Words you leave out stay English:

```lua
PdIme.interfaces.id = { title = "Metode input", back = "Kembali", space = "Spasi", cancel = "Batal", accept = "OK", delete = "Hapus" }
PdIme.methods["ko-2set"].names.id = "Bahasa Korea"
PdIme.setInterface("id")
```

`space`, `cancel`, and `accept` sit on keys with room for 43 px. The default fonts have no accented letters such as é, so a language that needs them also needs [your own font](#fonts).

## Fonts

Each language comes with a 12 px font. The language files don't pull it in by themselves, so import it as well, for example `pd-ime/fonts/ko`.

To use your own font, pass it and drop those imports:

```lua
PdIme.new({ font = playdate.graphics.font.new("fonts/my-font"), onDone = done })
```

- It can be up to 22 px high.
- Characters it lacks are never offered, and languages it lacks are not in the list.
- Korean needs all 11,172 syllables, because a syllable passes through others while it is typed.
- Japanese needs all hiragana and katakana, small ones and ゔ and ヴ included, and ー.
- Zhuyin needs the letters ㄅ to ㄩ and the tone marks ˊ ˇ ˋ ˙.
- The keyboard's own words and the keys ゛, ゜, and 小 need nothing from your font. If it lacks them, or if a word is too wide for its key, the small default font takes over, as long as it has every letter.

Remember to [delete the default fonts](installation.md#keep-your-game-small) you no longer import.

The default fonts each cover one language. A name like 李한 mixes two, so draw it with [`PdIme.drawText`](api.md#pdimedrawtexttext-x-y), or with a font of yours that has both.

## Frame

`drawFrame` replaces the border and the background. It gets the box that the keyboard fills:

```lua
PdIme.new({
	drawFrame = function(x, y, width, height)
		playdate.graphics.clear()
		playdate.graphics.setLineWidth(2)
		playdate.graphics.drawRect(x, y, width, height)
	end,
	onDone = done,
})
```

The keyboard draws the title, the text, and the keys itself, so everything keeps its place.

## Screen size

Without `width` and `height`, the keyboard fills the Playdate's 400 × 240. Larger sizes get wider keys and more rows of characters. That helps if your game also runs in a window on other systems.

## Text length

`minLength` and `maxLength` count characters: 剑, 한, and a are 1 each. Pass `measure` to count in another way.

By bytes, for a save file with fixed fields:

```lua
PdIme.new({ maxLength = 24, measure = function(text) return #text end, onDone = done })
```

By width in your own font, to fit a box on the screen:

```lua
PdIme.new({ maxLength = 96, measure = function(text) return font:getTextWidth(text) end, onDone = done })
```

`*` and `_` cannot be typed, because `playdate.graphics.drawText` reads them as bold and italics.
