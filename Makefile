# dockerpen is one native file: pencere's Lua runner with the program (src/program/), the page
# (src/view/page.lua) and the pictures (src/assets/) packed into it. The gate and the steps of a
# release are here; RELEASING.md says in what order and why.
.PHONY: check fmt lint build dev test test-page test-reading test-binary test-tools release-prepare release publish pen-dist dist-ci dist-fetch

# What dockerpen ships: macOS on Apple silicon and Linux on both architectures (bateri, the terminal
# that shows the view, runs on Apple silicon only). The pencere it is built, tested and released
# with (pencere, fake-host, pencere-ref) and the files of its release (dist, sums) are tools/pen.mk.
NAME = dockerpen
TARGETS = aarch64-apple-darwin aarch64-unknown-linux-musl x86_64-unknown-linux-musl
PACKAGE_VERSION = $(shell node tools/release.mjs version)
.DEFAULT_GOAL := check
include tools/pen.mk

# The Lua files are formatted with StyLua (cargo install stylua --locked --features luau).
STYLUA ?= stylua

# fmt formats the Lua files.
fmt:
	$(STYLUA) src test

# lint is the formatting, checked.
lint:
	@command -v "$(STYLUA)" >/dev/null || { echo "lint: StyLua is not installed: cargo install stylua --locked --features luau"; exit 1; }
	$(STYLUA) --check src test

# build makes dist/dockerpen, the program for this machine, as one file.
build: pencere
	"$(PENCERE)" build --name $(NAME) -o dist/dockerpen

# dev runs dockerpen from its files in this pane, and again when one of them changes: in a pane of
# a terminal that hosts pencere (bateri). What it prints goes to .pencere/log.
dev: pencere
	"$(PENCERE)" dev --name $(NAME)

# test-page runs the page against the kit's page API, with the program's pieces it leans on, in
# the runner (the page is Lua, and the runner is the Lua there is to run it).
test-page: pencere
	PENCERE="$(PENCERE)" PENCERE_PRELUDE="$(PRELUDE)" node --test test/lua.test.mjs

# test-reading sets what an agent reads of the page, in a few states, against the goldens of
# test/reading/goldens, and holds each reading to the reading audit (a control with no name, an item said
# twice, a modal's page read behind it): the page is opened in pencere's runner of tests, built in
# PENCERE_SRC. PENCERE_BLESS=1 writes the goldens.
PENCERE_TEST ?= $(PENCERE_SRC)/target/release/pencere-test
pencere-test: pencere-src
	cd "$(PENCERE_SRC)" && cargo build --release -p pencere-test
test-reading: pencere-test
	READING_GOLDENS="$(CURDIR)/test/reading/goldens" "$(PENCERE_TEST)" test/reading/reading_test.lua --root . --jobs 1

# test-binary runs the program, dist/dockerpen (DOCKERPEN_BIN, a file of a release too), in a pane
# under the stand-in terminal, with a stand-in docker: the calls and topics of the page. Nothing in
# it is skipped; a program or a stand-in that is not there stops the run.
DOCKERPEN_BIN ?= dist/dockerpen
test-binary: pencere fake-host
	PENCERE_FAKE_HOST="$(FAKE_HOST)" DOCKERPEN_BIN="$(DOCKERPEN_BIN)" node --test test/program.test.mjs

# test-tools runs the tests of the installer (install.sh), against a stand-in for GitHub, and of the
# release checks (tools/release-files.mjs), against a directory of their own.
test-tools:
	node --test test/install.test.mjs test/release.test.mjs

test: test-page test-reading test-binary test-tools

# check is the gate: formatting, the program built, the page's tests and the built program held
# to what the page expects of it.
check: lint build test

# release-prepare sets the version and dates the changelog's Unreleased section.
release-prepare:
	@test -n "$(VERSION)" || { echo "usage: make release-prepare VERSION=<x.y.z>"; exit 2; }
	node tools/release.mjs prepare $(VERSION)

# The files of a release are built on GitHub's machines by pencere's pen-dist workflow, which
# .github/workflows/dist.yml calls at a commit of pencere, and taken here by that commit's
# tools/pen-dist.mjs, fetched into .cache/pen-dist: what builds them and what takes them are of one
# commit (RELEASING.md). The script runs where the signing key is, so it is taken only at a full
# commit that pencere's main has: GitHub serves a fork's commit at the repository's own address too.
# This block is the same in every pen.
PEN_DIST_REF = $(shell sed -n 's|^ *uses: bateri/pencere/\.github/workflows/pen-dist\.yml@\([0-9a-f]\{40\}\)\( .*\)\{0,1\}$$|\1|p' .github/workflows/dist.yml)
PEN_DIST = .cache/pen-dist/$(PEN_DIST_REF).mjs

pen-dist:
	@test "$(words $(PEN_DIST_REF))" = 1 || { echo "pen-dist: .github/workflows/dist.yml must call the pen-dist workflow once, at a full commit"; exit 1; }
	@test -s "$(PEN_DIST)" || { \
		status=$$(gh api "repos/bateri/pencere/compare/main...$(PEN_DIST_REF)" --jq .status) || exit 1; \
		case "$$status" in behind|identical) ;; *) echo "pen-dist: $(PEN_DIST_REF) is not a commit of pencere's main ($$status)"; exit 1;; esac; \
		mkdir -p .cache/pen-dist && \
		curl -fsSL "https://raw.githubusercontent.com/bateri/pencere/$(PEN_DIST_REF)/tools/pen-dist.mjs" -o "$(PEN_DIST).part" && \
		mv "$(PEN_DIST).part" "$(PEN_DIST)"; }

# dist-ci pushes the release commit to release/v<version>, which starts the gate and the build on
# GitHub, waits for the build, and takes its files into dist/release when their attestations say
# the workflow built them from this commit. dist-fetch takes the files of a commit's newest green
# build again (COMMIT=<sha>, HEAD; OUT=<dir>, dist/release). Both are steps of a release: run on
# the maintainer's word.
dist-ci: pen-dist
	node "$(PEN_DIST)" release $(PACKAGE_VERSION)

dist-fetch: pen-dist
	node "$(PEN_DIST)" fetch $(if $(COMMIT),--commit $(COMMIT)) $(if $(OUT),--out $(OUT))

# release takes the gate's result on GitHub for the release commit (check.yml, on Linux and macOS:
# it ran when dist-ci pushed the commit) instead of running it here again, checks again that the
# executables of dist/release were built from that commit, runs the release checks, then tags.
# Nothing is pushed.
release: pen-dist
	node "$(PEN_DIST)" gate
	node tools/release.mjs tag

# publish pushes main and the tag, makes the GitHub release with the files of dist/release, and
# deletes the release branch dist-ci pushed. Publishing: run on the maintainer's word.
publish:
	node tools/release.mjs publish
	-@git push -q origin --delete release/v$(PACKAGE_VERSION) 2>/dev/null
