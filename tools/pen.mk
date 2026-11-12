# The pencere a pen is built, tested and released with, and the files of its release: the part of
# a pen's Makefile that is the same for every pen written in Lua. The Makefile sets NAME, TARGETS
# (the targets it ships) and PACKAGE_VERSION (the version of the release), then includes it.
#
# pencere is the `pencere` command (the runner the program is packed into, and `pencere dist`, which
# signs a release), its stand-in terminal the end-to-end tests play the pen in (pencere-fake-host)
# and the prelude of its kit, the page API the page's tests run the page against. All of it comes
# from one checkout of pencere, PENCERE_SRC, and is built there by `make pencere` and `make
# fake-host`, which the steps that need them run first.
#
# By default it is pencere at the commit in tools/pencere-ref, fetched into PENCERE_CACHE (below):
# the pen is built, tested and released with that pencere and nothing else, on any machine. To work
# against another checkout, a pencere you are changing, name it; one that is not at tools/pencere-ref
# is said to be so:
#
#   make dev PENCERE_SRC=../pencere
#
# `make pencere-pin` moves the pin to the head of pencere's main (REF=<branch, tag or commit> to
# another).
.PHONY: pencere-src pencere fake-host pencere-ref pencere-dir pencere-pin runner runners pack dist sums

PENCERE_GIT = https://github.com/bateri/pencere
PENCERE_REF := $(shell cat tools/pencere-ref)
# Every pen, and every worktree of one, built on the same ref shares one checkout of pencere and its
# target, in PENCERE_HOME (~/.cache/pencere-build, or under XDG_CACHE_HOME): a folder for each ref,
# made whole once and never changed after. Cargo locks a target that two builds share.
PENCERE_HOME ?= $(or $(XDG_CACHE_HOME),$(HOME)/.cache)/pencere-build
PENCERE_CACHE = $(PENCERE_HOME)/$(PENCERE_REF)
PENCERE_SRC ?= $(PENCERE_CACHE)
PENCERE ?= $(PENCERE_SRC)/target/release/pencere
FAKE_HOST ?= $(PENCERE_SRC)/target/release/pencere-fake-host
PRELUDE ?= $(PENCERE_SRC)/kit/luau/prelude
# Where the runners are, one for each target (pencere-<target>), with the commit of pencere each
# was built from beside it (pencere-<target>.commit).
RUNNERS ?= dist/runners
# The file of a release for a target.
RELEASE_FILE = dist/release/$(NAME)-$(PACKAGE_VERSION)-$(1)

# pencere-src makes PENCERE_SRC ready: fetched at tools/pencere-ref when it is the cache, and said
# to be off it when it is a checkout of one's own. The fetch is made in a folder of its own and moved
# to PENCERE_CACHE when it is whole, so that two pens that fetch the same ref together cannot spoil
# it: the one that is late throws its copy away.
pencere-src:
	@ref="$(PENCERE_REF)"; test -n "$$ref" || { echo "pencere: tools/pencere-ref names no pencere"; exit 1; }; \
	if [ "$(PENCERE_SRC)" = "$(PENCERE_CACHE)" ]; then \
		if [ ! -f "$(PENCERE_CACHE)/.git/pencere-fetched" ]; then \
			[ ! -e "$(PENCERE_CACHE)" ] || { echo "pencere: $(PENCERE_CACHE) was not fetched whole: remove it"; exit 1; }; \
			echo "pencere: fetching $(PENCERE_GIT) at $$ref into $(PENCERE_CACHE)"; \
			mkdir -p "$(PENCERE_HOME)" && tmp=$$(mktemp -d "$(PENCERE_HOME)/.fetch.XXXXXX") || exit 1; \
			trap 'rm -rf "$$tmp"' EXIT HUP INT TERM; \
			git init -q "$$tmp" && \
			git -C "$$tmp" fetch -q --depth 1 "$(PENCERE_GIT)" "$$ref" && \
			git -C "$$tmp" checkout -q --detach FETCH_HEAD && \
			echo "$$ref" > "$$tmp/.git/pencere-fetched" || exit 1; \
			if [ ! -f "$(PENCERE_CACHE)/.git/pencere-fetched" ]; then \
				mv "$$tmp" "$(PENCERE_CACHE)" || exit 1; \
				rm -rf "$(PENCERE_CACHE)/$${tmp##*/}"; \
			fi; \
		fi; \
	else \
		head=$$(git -C "$(PENCERE_SRC)" rev-parse HEAD 2>/dev/null); \
		want=$$(git -C "$(PENCERE_SRC)" rev-parse -q --verify "$$ref^{commit}" 2>/dev/null); \
		[ -n "$$head" ] && [ "$$head" = "$$want" ] || \
			echo "pencere: $(PENCERE_SRC) is at $${head:-no commit}, not at $$ref (tools/pencere-ref)"; \
	fi

# pencere builds the `pencere` command in PENCERE_SRC, so that it is what its prelude is.
pencere: pencere-src
	@command -v cargo >/dev/null || { echo "pencere: cargo is not installed: pencere is built from its source (https://rustup.rs)"; exit 1; }
	cd "$(PENCERE_SRC)" && cargo build --release -p pencere-cli

# fake-host builds the stand-in terminal in PENCERE_SRC.
fake-host: pencere-src
	@command -v cargo >/dev/null || { echo "pencere: cargo is not installed: pencere is built from its source (https://rustup.rs)"; exit 1; }
	cd "$(PENCERE_SRC)" && cargo build --release -p pencere-fake-host

# pencere-ref says which pencere tools/pencere-ref takes.
pencere-ref:
	@echo "$(PENCERE_REF)"

# pencere-dir says where the checkout of that pencere and its target are, fetched yet or not.
pencere-dir:
	@echo "$(PENCERE_CACHE)"

# pencere-pin writes into tools/pencere-ref the commit that REF (a branch, a tag or a whole commit
# of pencere; main if none) is at, whole: the pin is always a commit, which a branch is not.
pencere-pin:
	@ref="$(or $(REF),main)"; \
	if printf '%s' "$$ref" | grep -Eqx '[0-9a-f]{40}'; then commit=$$ref; else \
		commit=$$(git ls-remote "$(PENCERE_GIT)" "refs/heads/$$ref" "refs/tags/$$ref" "refs/tags/$$ref^{}" | \
			awk '$$2 ~ /\^\{\}$$/ { peeled = $$1 } { any = $$1 } END { print peeled ? peeled : any }'); \
	fi; \
	[ -n "$$commit" ] || { echo "pencere-pin: $(PENCERE_GIT) has no branch or tag '$$ref' (a commit is named whole)"; exit 1; }; \
	echo "$$commit" > tools/pencere-ref; \
	echo "pencere-pin: tools/pencere-ref is $$commit ($$ref), was $(PENCERE_REF)"

# runner builds the runner of TARGET from PENCERE_SRC into RUNNERS, with pencere's own recipe for
# it (`make runner` there: a Linux one in Docker, a Mac one on Apple silicon).
runner: pencere-src
	@test -n "$(TARGET)" || { echo "usage: make runner TARGET=<one of $(TARGETS)>"; exit 2; }
	mkdir -p "$(RUNNERS)"
	cd "$(PENCERE_SRC)" && env MAKEFLAGS= MAKELEVEL= make runner TARGET="$(TARGET)" OUT="$(abspath $(RUNNERS))/pencere-$(TARGET)"
	git -C "$(PENCERE_SRC)" rev-parse HEAD > "$(RUNNERS)/pencere-$(TARGET).commit"

# runners builds the runner of every one of TARGETS on this machine: on a Mac with Docker, the Linux
# one of the other architecture emulated.
runners:
	@for target in $(TARGETS); do $(MAKE) --no-print-directory runner TARGET=$$target || exit 1; done

# pack packs the pen, by the command of PENCERE_SRC, into the runner of TARGET in RUNNERS, which
# must be of the same commit of pencere: the file of the release for that target.
pack: pencere
	@test -n "$(TARGET)" || { echo "usage: make pack TARGET=<one of $(TARGETS)>"; exit 2; }
	@test -s "$(RUNNERS)/pencere-$(TARGET)" || { echo "pack: no runner for $(TARGET) in $(RUNNERS): make runner TARGET=$(TARGET)"; exit 1; }
	@commit=$$(git -C "$(PENCERE_SRC)" rev-parse HEAD); \
	[ "$$(cat "$(RUNNERS)/pencere-$(TARGET).commit" 2>/dev/null)" = "$$commit" ] || \
		{ echo "pack: the runner for $(TARGET) in $(RUNNERS) is not of pencere $$commit, which packs: make runner TARGET=$(TARGET)"; exit 1; }
	mkdir -p dist/release
	"$(PENCERE)" build --name $(NAME) --target $(TARGET) --runner "$(RUNNERS)/pencere-$(TARGET)" -o $(call RELEASE_FILE,$(TARGET))

# dist makes the file of a release for one target (TARGET, one of TARGETS) into dist/release, as
# dockerpen-<version>-<target>: pencere's runner for the target, built here from PENCERE_SRC (when
# RUNNERS has none of that commit yet: a Mac one on Apple silicon, a Linux one in pencere's Docker
# image, the one of the architecture this machine is not emulated), with dockerpen packed into it.
# `make sums` then names the files where they are together and signs the app.json that says what
# they are. Without TARGET it makes the three, into a dist/release made new.
ifeq ($(TARGET),)
dist:
	rm -rf dist/release
	@for target in $(TARGETS); do $(MAKE) --no-print-directory dist TARGET=$$target || exit 1; done
else
dist: pencere-src
	@case " $(TARGETS) " in *" $(TARGET) "*) ;; *) echo "dist: $(TARGET) is not one of: $(TARGETS)"; exit 2;; esac
	@commit=$$(git -C "$(PENCERE_SRC)" rev-parse HEAD); \
	if [ -s "$(RUNNERS)/pencere-$(TARGET)" ] && [ "$$(cat "$(RUNNERS)/pencere-$(TARGET).commit" 2>/dev/null)" = "$$commit" ]; then \
		echo "dist: the runner for $(TARGET) in $(RUNNERS) is of pencere $$commit"; \
	else \
		$(MAKE) --no-print-directory runner TARGET=$(TARGET) || exit 1; \
	fi
	@$(MAKE) --no-print-directory pack TARGET=$(TARGET)
endif

# sums writes the SHA256SUMS of the files of dist/release, then the app.json that names them and its
# signature (`pencere dist`, which signs with the key `pencere key` made: ~/.config/pencere/
# signing.key, or the one PENCERE_SIGNING_KEY names). A terminal that follows dockerpen reads those
# two. What the program needs of its terminal in app.json comes from the program itself, the file
# of this machine's target, started once. DIST_FLAGS goes to `pencere dist`: --base, --previous.
#
# On release day PENCERE must be a pencere that has `dist` and is the one tools/pencere-ref names
# (PENCERE_REF): `make pencere` builds it. A release made with another one has an app.json that
# the pencere dockerpen is built with did not write.
DIST_FLAGS ?=
sums:
	cd dist/release && { sha256sum $(NAME)-* 2>/dev/null || shasum -a 256 $(NAME)-*; } > SHA256SUMS
	@cat dist/release/SHA256SUMS
	@test -x "$(PENCERE)" || { echo "sums: no pencere at $(PENCERE): make pencere, or PENCERE=<a pencere command that has dist>"; exit 1; }
	"$(PENCERE)" dist --files dist/release --name $(NAME) $(DIST_FLAGS) $(PACKAGE_VERSION)
