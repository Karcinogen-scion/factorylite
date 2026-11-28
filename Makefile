CONCEPT_OUT := docs/concept

.PHONY: concept
concept:
	cd tools/concept_art && python3 sheet.py ../../$(CONCEPT_OUT) && python3 scene.py ../../$(CONCEPT_OUT) && python3 ui.py ../../$(CONCEPT_OUT) && python3 screens.py ../../$(CONCEPT_OUT) && python3 vacuum.py ../../$(CONCEPT_OUT) && python3 twoinput.py ../../$(CONCEPT_OUT) && python3 research.py ../../$(CONCEPT_OUT)
