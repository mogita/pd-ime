PLAYDATE_SDK_PATH ?= $(shell egrep '^\s*SDKRoot' ~/.Playdate/config 2>/dev/null | head -n 1 | cut -c9-)
PDC = "$(PLAYDATE_SDK_PATH)/bin/pdc" -sdkpath "$(PLAYDATE_SDK_PATH)"
LUA ?= lua
LOVE ?= love

.PHONY: help
help:
	@echo "  test     - Run the Lua tests (needs Lua 5.4)"
	@echo "  packages - Check that a game only ships the language it imports, with its font (needs Lua 5.4 and the Playdate SDK)"
	@echo "  zips     - Pack the downloads of a release into build/release and try each in an empty game (needs Lua 5.4 and the Playdate SDK)"
	@echo "  love     - Play the example from docs/love.md in an empty LÖVE game (needs LÖVE 11)"
	@echo "  example  - Build the example game to build/example.pdx"
	@echo "  run      - Build the example and open it in Playdate Simulator (macOS)"
	@echo "  data     - Make the tables in pd-ime/data again (needs Python 3)"
	@echo "  fonts    - Make the fonts in pd-ime/fonts again (needs uv)"

.PHONY: test
test:
	@$(LUA) tests/run.lua

.PHONY: packages
packages:
	@PDC='$(PDC)' LUA='$(LUA)' sh tests/packages.sh

.PHONY: zips
zips:
	@PDC='$(PDC)' sh tools/zips.sh
	@PDC='$(PDC)' LUA='$(LUA)' sh tests/zips.sh

.PHONY: love
love:
	@LOVE='$(LOVE)' sh tests/love.sh

.PHONY: example
example:
	@mkdir -p build
	@$(PDC) -I . example/source build/example.pdx

.PHONY: run
run: example
	@open -a "$(PLAYDATE_SDK_PATH)/bin/Playdate Simulator.app" build/example.pdx

.PHONY: data
data:
	@python3 tools/pinyin.py
	@python3 tools/traditional.py
	@python3 tools/japanese.py

.PHONY: fonts
fonts:
	@uv run -q --script tools/fonts.py
