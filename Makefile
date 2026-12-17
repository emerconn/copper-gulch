.PHONY: help run editor check test lint format export web

help:
	@printf '%s\n' \
	  'make run     Play the game' \
	  'make editor  Open the Godot editor' \
	  'make check   Run the full CI checks' \
	  'make test    Import, smoke-test startup and run scene tests' \
	  'make lint    Check GDScript formatting and lint' \
	  'make format  Reformat project GDScript in place' \
	  'make export  Build the Linux x86_64 debug executable' \
	  'make web     Export the release game to builds/web/'

run:
	godot --path . $(GODOT_ARGS)

editor:
	godot --editor --path . $(GODOT_ARGS)

check test lint format:
	python3 tools/check.py $@

export:
	mkdir -p builds
	touch builds/.gdignore
	godot --headless --path . --export-debug Linux builds/copper-gulch.x86_64
	test -x builds/copper-gulch.x86_64

web:
	mkdir -p builds/web
	touch builds/.gdignore
	godot --headless --path . --export-release Web builds/web/index.html
	cp tools/web/fullscreen.js tools/web/loading.css tools/web/star.svg tools/web/apple-touch-icon.png tools/web/game.webmanifest \
		assets/fonts/Rye-Regular.ttf assets/fonts/rye-OFL.txt builds/web/
	sed -i -e "s|loading\.css|loading.css?v=$$(cksum < tools/web/loading.css | cut -d' ' -f1)|" \
		-e '/<meta name="viewport"/r tools/web/mobile.html' \
		-e '/<meta name="viewport"/d' builds/web/index.html
	sed -i "s|fullscreen\.js|fullscreen.js?v=$$(cksum < tools/web/fullscreen.js | cut -d' ' -f1)|" builds/web/index.html
	grep -q 'viewport-fit=cover' builds/web/index.html
	grep -Eq 'loading\.css\?v=[0-9]+' builds/web/index.html
	grep -Eq 'fullscreen\.js\?v=[0-9]+' builds/web/index.html
	test -s builds/web/index.wasm
	test -s builds/web/index.pck
