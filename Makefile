CONCEPT_OUT := docs/concept
GAME_FILES := main.lua conf.lua src assets data

.PHONY: help concept assets test love run clean

help:
	@echo "make test     run headless tests (needs luajit)"
	@echo "make run      run the game (needs love 11.5)"
	@echo "make love     package build/factorylite.love"
	@echo "make assets   regenerate palette, fonts and icons from tools/concept_art"
	@echo "make concept  regenerate the concept art in docs/concept"

concept:
	cd tools/concept_art && python3 sheet.py ../../$(CONCEPT_OUT) && python3 scene.py ../../$(CONCEPT_OUT) && python3 ui.py ../../$(CONCEPT_OUT) && python3 screens.py ../../$(CONCEPT_OUT) && python3 vacuum.py ../../$(CONCEPT_OUT) && python3 twoinput.py ../../$(CONCEPT_OUT) && python3 research.py ../../$(CONCEPT_OUT)

assets:
	python3 tools/export_assets.py
	python3 tools/export_tiles.py
	python3 tools/export_buildings.py

test:
	luajit tests/run.lua

love:
	mkdir -p build
	rm -f build/factorylite.love
	zip -9 -q -r build/factorylite.love $(GAME_FILES) -x '*.DS_Store'

run:
	love .

clean:
	rm -rf build dist
