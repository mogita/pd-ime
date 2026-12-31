# Testing

A quick way to check pd-ime in your game without pressing buttons yourself. It also works for scripts and AI agents.

## Is the right thing in the build?

The input methods in it, next to `keyboard`, `interface`, and `fonts/interface`:

```sh
LC_ALL=C grep -a -o 'pd-ime/[a-z0-9/-]*' build/Game.pdx/main.pdz | sort -u
```

Files that ship without being used. This should print nothing; [Keep your game small](installation.md#keep-your-game-small) says what to delete.

```sh
find build/Game.pdx/pd-ime -type f ! -path '*/licenses/*'
```

## Does typing work?

Copy your source folder to `copy`, give the copy its own `bundleID` in `pdxinfo`, and add this to the end of its `main.lua`. It opens the keyboard with A, types, and accepts. It expects the open keyboard in a variable called `keyboard`, like in the [quick start](../README.md#quick-start).

```lua
local KEYS, PICK = { "ㅎ", "ㅏ", "ㄴ", "ㄱ", "ㅡ", "ㄹ" }, nil -- Korean: 한글
-- local KEYS, PICK = { "j", "i", "a", "n" }, 5 -- Chinese: the fifth character for jian, 剑

local pressed
playdate.buttonJustPressed = function(button) return pressed == button end
playdate.buttonIsPressed = playdate.buttonJustPressed
local function tap(button)
	pressed = button
	coroutine.yield()
	pressed = nil
	coroutine.yield()
end
-- Puts the cursor on a key, without walking there with the D-pad.
local function go(label)
	for _, key in ipairs(keyboard.keys) do
		if key.label == label and keyboard.usable[key] then
			keyboard.key, keyboard.pick = key, nil
			return
		end
	end
	error("no key to press: " .. label)
end
local function save(name)
	playdate.simulator.writeToFile(playdate.graphics.getDisplayImage(), "/tmp/pd-ime-" .. name .. ".png")
end

local steps = coroutine.create(function()
	tap(playdate.kButtonA)
	for _, key in ipairs(KEYS) do
		go(key)
		tap(playdate.kButtonA)
	end
	save("typing")
	if PICK then
		keyboard.pick = PICK
		tap(playdate.kButtonA)
	end
	-- text is finished; shown is the character still being typed
	print("typed", keyboard.text .. keyboard.shown)
	go(keyboard.words.accept)
	tap(playdate.kButtonA)
	save("done")
	print("done", keyboard == nil)
end)
local update = playdate.update
function playdate.update()
	if coroutine.status(steps) ~= "dead" then
		local ok, message = coroutine.resume(steps)
		if not ok then print("failed", message) end
	end
	update()
end
```

Build the copy and run it in the Simulator:

```sh
mkdir -p build && pdc copy build/Copy.pdx
```

The console prints `typed` with the text, then `done true`. If something goes wrong, it prints `failed` and why. Two pictures in `/tmp` show the rest: `pd-ime-typing.png` has the text on the keyboard, and `pd-ime-done.png` has the screen of your game after OK.

## Without a window in the way

On macOS, this runs the Simulator without bringing it to the front. `script` is there because the Simulator holds back its output when it goes to a plain file:

```sh
script -q -t 0 build/log.txt "$PLAYDATE_SDK_PATH/bin/Playdate Simulator.app/Contents/MacOS/Playdate Simulator" build/Copy.pdx < /dev/null > /dev/null &
```

Wait until this prints a line:

```sh
grep -aE '^(done|failed)' build/log.txt
```

The Simulator may ignore a plain `kill`, so end the process you started with `kill -9`.
