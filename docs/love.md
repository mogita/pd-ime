# LÖVE

pd-ime also runs in games made with [LÖVE](https://love2d.org) 11. One extra file, `love.lua`, stands in for the Playdate. The keyboard behaves the same and looks the same, pixel for pixel.

It is for players with a gamepad. Players with a real keyboard are better off with the input method of their system, which LÖVE passes on in [`love.textinput`](https://love2d.org/wiki/love.textinput).

- [Quick start](#quick-start)
- [What is different from the Playdate](#what-is-different-from-the-playdate)

## Quick start

1. Unzip your languages and `pd-ime-love.zip` into the folder of your game:

	```sh
	for part in zh-hans ko love; do
		curl -fLO "https://github.com/mogita/pd-ime/releases/latest/download/pd-ime-$part.zip"
		unzip -qo "pd-ime-$part.zip"
	done
	```

2. Open the keyboard when the player presses A, and show the name afterwards. This is a complete `main.lua`:

	```lua
	local PdIme = require("pd-ime.love")
	PdIme.import("zh-hans-pinyin")
	PdIme.import("ko-2set")

	local name, keyboard = "", nil

	local function askName()
		keyboard = PdIme.new({
			title = "名字",
			text = name,
			onDone = function(text)
				name = text or name -- text is nil if the player cancels
				keyboard = nil
			end,
		})
	end

	function love.gamepadpressed(_, button)
		if button == "a" and not keyboard then askName() end
	end

	function love.keypressed(key)
		if key == "return" and not keyboard then askName() end
	end

	function love.update(dt)
		if keyboard then keyboard:update(dt) end
	end

	function love.draw()
		if keyboard then
			keyboard:draw()
		else
			love.graphics.print("Press A or Return", 20, 20)
			love.graphics.scale(2)
			PdIme.drawText(name, 10, 30)
		end
	end
	```

No gamepad at hand? The arrow keys, Return, and Backspace work too.

## What is different from the Playdate

Everything else is as in the [API reference](api.md) and in [Customization](customization.md).

**Loading.** `require` returns `PdIme`, and nothing becomes global. `PdIme.import(id)` adds an input method by its [id](api.md#pdimemethods), in the order of the list that players see. Fonts need no import. The folder can be anywhere in your game, for example with `require("libs.pd-ime.love")`.

**Update.** `keyboard:update(dt)` takes the `dt` of `love.update`. It reads the buttons itself, so you don't have to pass on any events. Your own callbacks still run while the keyboard is open, so let them do nothing then.

| Playdate | Gamepad | Keyboard |
| --- | --- | --- |
| D-pad | D-pad | Arrow keys |
| A | A | Return |
| B | B | Backspace |
| Crank | None | None |

**Size.** The keyboard fills the window, enlarged by the largest whole number at which 400 × 240 still fits. What is left over makes the keys wider and adds rows of characters. It follows when the window changes its size. If your game draws at a fixed size of its own, pass that as `width` and `height`. Then the keyboard is drawn at the top left of wherever your game draws, moved and scaled like the rest.

**Looks.** `font` takes a LÖVE font whose `getHeight()` is at most 22. The keyboard is drawn small and then enlarged, so a pixel font looks sharpest. `drawFrame` draws with `love.graphics`. Keep the background bright, because the text is black:

```lua
PdIme.new({
	font = love.graphics.newFont("my-font.ttf", 14),
	drawFrame = function(x, y, width, height)
		love.graphics.clear(1, 0.95, 0.8)
		love.graphics.setColor(0, 0, 0)
		love.graphics.rectangle("line", x + 0.5, y + 0.5, width - 1, height - 1)
	end,
	onDone = done,
})
```

**Drawing names.** `PdIme.drawText` uses the current color.
