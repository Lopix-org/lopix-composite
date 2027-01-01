FICSHC ?= $(if $(wildcard ../../FicshScript/build/ficshc),../../FicshScript/build/ficshc,ficshc)
FLAGS = -I src --mem-warnings-as-errors --mem-strict-static -Wmem-unchecked-alloc -O2
TESTFLAGS = $(FLAGS) -I tests
SOURCES = $(wildcard src/*/*.fsc) src/main.fsc
.PHONY: all check test strict clean compiler
all: build/lopix-composite
compiler:
	@$(FICSHC) --version 2>&1 | grep -E 'ficshc 26\.3\.(3\.1|4\.0|4\.1) '
build:
	mkdir -p build
build/lopix-composite: $(SOURCES) VERSION Makefile | compiler build
	$(FICSHC) $(FLAGS) src/main.fsc -o $@
TESTS = observer session run
TOOLS = $(addprefix build/,$(TESTS))
build/run: $(SOURCES)
build/session: $(SOURCES) tests/delivery.fsc tests/motion.fsc tests/timed.fsc
build/panel: $(SOURCES) tests/observer.fsc tests/session.fsc tests/delivery.fsc tests/motion.fsc tests/timed.fsc
build/%: tests/%.fsc tests/process.fsc src/x11/api.fsc Makefile | compiler build
	$(FICSHC) $(TESTFLAGS) $< -o $@
check: compiler
	$(FICSHC) $(FLAGS) --check src/main.fsc
	$(FICSHC) $(TESTFLAGS) --check tests/observer.fsc
	$(FICSHC) $(TESTFLAGS) --check tests/session.fsc
	$(FICSHC) $(TESTFLAGS) --check tests/panel.fsc
	$(FICSHC) $(TESTFLAGS) --check tests/run.fsc
# The server to test with, as in the other repositories.
ifdef SERVER
export LOPIX_SERVER := $(abspath $(SERVER))
endif
test: all $(TOOLS)
	build/run
.PHONY: test-controls test-effects test-backend test-pacing test-panel
test-panel: all build/observer build/panel build/run
	build/run panel
test-controls: all $(TOOLS)
	build/run controls
test-effects: all $(TOOLS)
	build/run effects
test-backend: all $(TOOLS)
	build/run backend
# Only when the user asks: opens the real graphics card.
.PHONY: test-backend-card
test-backend-card: all $(TOOLS)
	build/run backend-card
test-pacing: all $(TOOLS)
	build/run pacing
# With MOTION_PICTURES=/folder also the pictures of each movement.
.PHONY: test-motion
test-motion: all $(TOOLS)
	build/run motion
# One of its sessions alone.
motion-lopix motion-xvfb motion-glx: all $(TOOLS)
	build/run $@
.PHONY: motion-lopix motion-xvfb motion-glx
# One of its sessions alone: through-lopix, through-xvfb or through-heads.
through-lopix through-xvfb through-heads: all $(TOOLS)
	build/run $@
# Small windows above a large one, on one server.
split-lopix split-xvfb: all $(TOOLS)
	build/run $@
.PHONY: split-lopix split-xvfb
# What depends on a moment, by a clock of the test.
timed-lopix timed-xvfb timed-heads timed-outputs: all $(TOOLS)
	build/run $@
.PHONY: timed-lopix timed-xvfb timed-heads timed-outputs
.PHONY: through-lopix through-xvfb through-heads
strict: check | build
	mkdir -p build/strict
	$(FICSHC) $(FLAGS) --memory=strict src/main.fsc -o build/strict/lopix-composite
	$(FICSHC) $(TESTFLAGS) --memory=strict tests/observer.fsc -o build/strict/observer
	$(FICSHC) $(TESTFLAGS) --memory=strict tests/session.fsc -o build/strict/session
	$(FICSHC) $(TESTFLAGS) --memory=strict tests/panel.fsc -o build/strict/panel
	$(FICSHC) $(TESTFLAGS) --memory=strict tests/run.fsc -o build/strict/run
	build/strict/run
	build/strict/run controls
	build/strict/run effects
	build/strict/run pacing
	build/strict/run motion
clean:
	rm -rf build

.PHONY: test-wm test-strict test-live
test-wm: all $(TOOLS)
	build/run wm
test-live: all build/run
	build/run live
.PHONY: test-delivery
test-delivery: all $(TOOLS)
	build/run delivery
test-strict: strict
