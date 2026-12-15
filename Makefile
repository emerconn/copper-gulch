.PHONY: help run editor check test lint format export

help:
	@printf '%s\n' \
	  'make run     Play the game' \
	  'make editor  Open the Godot editor' \
	  'make check   Run the full CI checks' \
	  'make test    Import, smoke-test startup and run scene tests' \
	  'make lint    Check GDScript formatting and lint' \
	  'make format  Reformat project GDScript in place' \
	  'make export  Build the Linux x86_64 debug executable'

run:
	godot --path . $(GODOT_ARGS)

editor:
	godot --editor --path . $(GODOT_ARGS)

check test lint format:
	python3 tools/check.py $@

export:
	mkdir -p builds
	godot --headless --path . --export-debug Linux builds/first-game.x86_64
	test -x builds/first-game.x86_64
