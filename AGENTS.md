# AGENTS.md

pd-ime is a text input library for Playdate games written in Lua. This is the short version for AI coding agents. Details are in [docs/](docs).

## Add pd-ime to a game

For a game made with LÖVE, follow [docs/love.md](docs/love.md) instead.

1. **Download** the zip of each language the game needs and unzip it into the source folder: [docs/installation.md](docs/installation.md). Take `pd-ime-all.zip` only if the game needs every language.
2. **Import** each input method and its font in `main.lua`. The [same table](docs/installation.md#download) lists them.
3. **Open the keyboard**, then update and draw it every frame. Start from the [quick start](README.md#quick-start), which is a complete `main.lua`. All options are in [docs/api.md](docs/api.md).
4. **Delete** what the game doesn't import: [Keep your game small](docs/installation.md#keep-your-game-small).
5. **Check** the build, and let a script type something in the Simulator: [docs/testing.md](docs/testing.md).

Easy to get wrong:

- `onDone` runs inside `keyboard:update()`. Check that the keyboard is still there before you draw it.
- `text` in `onDone` is `nil` if the player cancels. Keep the old value then.
- While the keyboard is open, nothing else may read buttons or draw. After it closes, clear the screen and draw your game again.
- The system font has kana, but no kanji, Chinese, or Korean. Show the text with `PdIme.drawText` or with a font that has the characters.
- In a game with several languages, call `PdIme.setInterface` at the start and whenever the player changes the language. It takes scripts, not regions: `zh-Hans`, not `zh-CN`.
- Leave `pd-ime/licenses` where it is. It has to ship with the game.

## Work on this repository

Read [docs/contributing.md](docs/contributing.md) first. It has the layout of the code, the steps for a new input method, and the rules.

```sh
make test       # needs Lua 5.4; LUA=lua5.4 picks another command
make packages   # also needs the Playdate SDK
make zips       # packs the downloads and tries each in an empty game
make love       # needs LÖVE 11; LOVE=<path> picks another command
make example    # builds the example game
```

Run all of them before you open a pull request. If you change an option or a function, update [docs/api.md](docs/api.md). If you change the README, change its translations as well.
