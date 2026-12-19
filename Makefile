FICSHC ?= $(if $(wildcard ../../FicshScript/build/ficshc),../../FicshScript/build/ficshc,ficshc)
FLAGS = -I src --mem-warnings-as-errors -O2
SOURCES = $(wildcard src/*/*.fsc) src/main.fsc
.PHONY: all check test strict clean compiler
all: build/lopix-composite
compiler:
	@$(FICSHC) --version 2>&1 | grep -F 'ficshc 26.3.3.1 '
build:
	mkdir -p build
build/lopix-composite: $(SOURCES) Makefile | compiler build
	$(FICSHC) $(FLAGS) src/main.fsc -o $@
build/observer: tests/observer.fsc src/x11/api.fsc Makefile | compiler build
	$(FICSHC) $(FLAGS) $< -o $@
check: compiler
	$(FICSHC) $(FLAGS) --check src/main.fsc
	$(FICSHC) $(FLAGS) --check tests/observer.fsc
test: all build/observer
	bash tests/run.sh build
strict: check | build
	mkdir -p build/strict
	$(FICSHC) $(FLAGS) --memory=strict src/main.fsc -o build/strict/lopix-composite
	$(FICSHC) $(FLAGS) --memory=strict tests/observer.fsc -o build/strict/observer
	bash tests/run.sh build/strict
clean:
	rm -rf build

.PHONY: test-wm test-strict
test-wm: all build/observer
	bash tests/run.sh build wm
test-strict: strict
