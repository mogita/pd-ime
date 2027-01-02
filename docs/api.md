# API reference

Importing an input method gives you one global, `PdIme`. In games made with LÖVE, [a few things differ](love.md#what-is-different-from-the-playdate).

| Name | What it does |
| --- | --- |
| [`PdIme.new(options)`](#pdimenewoptions) | Opens a keyboard |
| [`keyboard:update()`](#keyboardupdate) and [`keyboard:draw()`](#keyboarddraw) | Run it, once per frame |
| [`PdIme.setInterface(language)`](#pdimesetinterfacelanguage) | Sets the language of the keyboard's own words |
| [`PdIme.drawText(text, x, y)`](#pdimedrawtexttext-x-y) | Draws text that mixes languages |
| [`PdIme.methods`](#pdimemethods), [`PdIme.interfaces`](#pdimeinterfaces), [`PdIme.version`](#pdimeversion) | The imported input methods, the keyboard's own words, and the version |

## `PdIme.new(options)`

Returns a keyboard that covers the screen until `onDone` runs. Only `onDone` is required.

```lua
keyboard = PdIme.new({
	title = "Name",
	text = player.name,
	maxLength = 8,
	onDone = function(text)
		player.name = text or player.name
		keyboard = nil
	end,
})
```

### Text

| Option | Type | Default | Description |
| --- | --- | --- | --- |
| `onDone` | `function(text)` | Required | Runs once at the end. `text` is `nil` if the player cancels, and never starts with a space. |
| `title` | string | Empty | Shown at the top. The font needs its characters: a Chinese title stays blank if your game only has the Korean font. |
| `text` | string | Empty | Text to start from |
| `minLength` | number | `1` | The shortest text that OK accepts. `0` allows an empty text. |
| `maxLength` | number | What fits on one line | The longest text |
| `measure` | `function(text)` | Counts characters | Returns how long a text is, for `minLength` and `maxLength`. See [Text length](customization.md#text-length). |

### Input methods

| Option | Type | Default | Description |
| --- | --- | --- | --- |
| `method` | string | The first one for the interface language | The [id](#pdimemethods) of the input method to start with |
| `methods` | table of strings | All imported ones | The ids that players can choose from, in this order |
| `onSwitch` | `function(id)` | None | Runs when the player switches. Save the `id` and pass it as `method` next time. |

### Looks

| Option | Type | Default | Description |
| --- | --- | --- | --- |
| `font` | font | The default fonts | Your own font, up to 22 px high. See [Fonts](customization.md#fonts). |
| `drawFrame` | `function(x, y, width, height)` | A thin border | Draws the background, and a frame around this box. See [Frame](customization.md#frame). |
| `width`, `height` | number | `400`, `240` | Size of the screen, at least 400 × 240 |

## `keyboard:update()`

Reads the buttons and the crank. Call it once per frame. `onDone` runs inside it, so check that the keyboard is still there before you draw it. The [quick start](../README.md#quick-start) shows how.

While the keyboard is open, nothing else in your game should read the buttons.

| Button | What it does |
| --- | --- |
| D-pad | Moves between keys and characters |
| A | Types the key or picks the character |
| B | Deletes. Hold it to delete more. With no text left, it cancels. |
| Crank | Moves through keys and characters faster |

To change something in the middle, players go up from the top row of keys into the text:

| Button | In the text |
| --- | --- |
| Left, right, crank | Moves the blinking cursor |
| B | Deletes the character before the cursor. At the front, it does nothing. |
| Down, A | Goes back to the keys. What is typed next goes where the cursor is. |
| Up | Goes to the bottom row |

Passing through the text changes nothing: a Korean syllable that is being typed stays open until the cursor moves.

<img src="images/cursor.png" width="400" alt="The cursor between two characters of a name">

`keyboard:update(crankChange)` takes the movement of the crank from you, in degrees, if your game has already read it.

## `keyboard:draw()`

Draws the keyboard over the whole screen. Once it is closed, your game has to draw the screen again. Your drawing settings, such as the draw offset or the font, are the same afterwards.

## `PdIme.setInterface(language)`

Sets the language of the words on the keyboard, such as Cancel, and of the names in the list. Call it at any time, even while the keyboard is open. Without it, the words follow the input method.

`language` is `en`, `zh-Hans`, `zh-Hant`, `ja`, or `ko`. Anything else gives English, unless you [add it](customization.md#the-keyboards-own-words).

## `PdIme.drawText(text, x, y)`

Draws text with the default fonts and returns its width. Each character comes from a font that has it, so it can show a name like 李한. Characters that none of the imported fonts has are left out. If your own font has all the characters you need, draw with that as usual.

## `PdIme.methods`

The imported input methods, in the order of your imports, and also by id: `PdIme.methods["ko-2set"]`.

| Id | Language | Typing |
| --- | --- | --- |
| `zh-hans-pinyin` | Simplified Chinese | Pinyin |
| `zh-hant-zhuyin` | Traditional Chinese | Zhuyin (Bopomofo), tones optional |
| `zh-hant-pinyin` | Traditional Chinese | Pinyin |
| `ja-kana` | Japanese | Kana chart |
| `ja-romaji` | Japanese | Romaji |
| `ko-2set` | Korean | Two-set keyboard |
| `en` | English | Letters |

Japanese text stays in hiragana unless the player picks its katakana or a kanji. Kanji come one at a time: 花 for はな, then 子 for こ. Only the kanji counts towards `maxLength`, so with one place left, ろう still becomes 郎.

## `PdIme.interfaces`

The keyboard's own words in each language, to [change or extend](customization.md#the-keyboards-own-words).

## `PdIme.version`

The version as a string, such as `"0.1.0"`.
