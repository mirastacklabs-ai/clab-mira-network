# SPDX-License-Identifier: Apache-2.0
# Course developer targets. All tools run in containers: install nothing on the host.
# `mira` is a download into the gitignored .dev/, not an install.

DOCKER      ?= docker --context colima
# Where labs run; the node image must be there.
LAB_DOCKER  ?= docker --context colima-mira-network
LAB_CONTEXT ?= colima-mira-network
# core's home for validate and verify. Not MIRA_LAB_HOME on purpose: the real ~/.mira-lab is never used.
LAB_HOME    ?= $(CURDIR)/.dev/home

VERSION      := $(shell awk '$$1 == "version:" {print $$2}' course.yaml)
IMAGE        := ghcr.io/mirastacklabs-ai/mira-network-node
MIRA_VERSION := 0.3.0
MIRA         := .dev/mira
MIRA_OS      := $(shell uname -s | tr '[:upper:]' '[:lower:]')
MIRA_ARCH    := $(patsubst x86_64,amd64,$(patsubst aarch64,arm64,$(shell uname -m)))
MIRA_TGZ     := mira_$(MIRA_VERSION)_$(MIRA_OS)_$(MIRA_ARCH).tar.gz
MIRA_URL     := https://github.com/mirastacklabs-ai/mira-lab-core/releases/download/v$(MIRA_VERSION)

# Images are pinned by digest: update tag and digest together.
MDLINT_IMAGE     ?= davidanson/markdownlint-cli2:v0.24.2@sha256:c768e94d8bb161c449bde28f60656929ca1f02c3010a405f65c9cac71563a889
SHELLCHECK_IMAGE ?= koalaman/shellcheck:v0.10.0@sha256:2097951f02e735b613f4a34de20c40f937a6c8f18ecb170612c88c34517221fb
YAMLLINT_IMAGE   ?= cytopia/yamllint:latest@sha256:3e9eb827ab2b12a5ea5f49d4257bb3aca94bba9f1ba427c8bc7f2456385a5204
TAR_IMAGE        ?= debian:trixie-slim@sha256:faa19aad47c2bab02ff384beff2e98af8a452d6a089015a639b502e123d48979

UID_GID := $(shell id -u):$(shell id -g)
RUN      = $(DOCKER) run --rm --user $(UID_GID) -v "$(CURDIR)":/w -w /w

.DEFAULT_GOAL := help
.PHONY: help lint lint-md lint-sh lint-yaml version-check contract-check rules-check sync-rules validate dev-mira \
        image image-smoke course.tar.gz verify clean

help: ## Show this help
	@awk 'BEGIN{FS=":.*## "} /^[a-zA-Z0-9_.-]+:.*## /{printf "  \033[36m%-15s\033[0m %s\n",$$1,$$2}' $(MAKEFILE_LIST)

lint: lint-md lint-sh lint-yaml version-check contract-check rules-check validate ## All checks

lint-md: ## Lint Markdown
	$(RUN) $(MDLINT_IMAGE) "**/*.md"

lint-sh: ## shellcheck every *.sh and every sh-shebang script under labs/*/files (and below), images/ and scripts/
	@files="$$(find images scripts $(wildcard labs/*/files) -type f | sort | while IFS= read -r f; do \
	  case "$$f" in (*.sh) echo "$$f" ;; (*) if head -n1 "$$f" | grep -q '^#!.*sh'; then echo "$$f"; fi ;; esac; done)"; \
	if [ -z "$$files" ]; then echo "lint-sh: no scripts"; else echo "lint-sh:" $$files; $(RUN) $(SHELLCHECK_IMAGE) -s sh $$files; fi

lint-yaml: ## Lint YAML
	$(RUN) $(YAMLLINT_IMAGE) --strict course.yaml $(wildcard labs/*/*.yaml labs/*/*.clab.yml .github/workflows/*.yml)

version-check: ## course.yaml version == every topology image tag (== TAG without "v" when TAG is set)
	@test -n "$(VERSION)" || { echo "FAIL: no version in course.yaml"; exit 1; }
	@rc=0; for f in labs/*/*.clab.yml; do \
	  refs="$$(sed -n 's|^ *image: *||p' "$$f")"; \
	  [ -n "$$refs" ] || { echo "FAIL: $$f names no image"; rc=1; continue; }; \
	  for r in $$refs; do [ "$$r" = "$(IMAGE):$(VERSION)" ] || { echo "FAIL: $$f image $$r != $(IMAGE):$(VERSION)"; rc=1; }; done; \
	done; \
	if [ -n "$${TAG:-}" ] && [ "$${TAG#v}" != "$(VERSION)" ]; then echo "FAIL: tag $$TAG != version $(VERSION)"; rc=1; fi; \
	exit $$rc

contract-check: ## telemetry off, defaults.kind set, every files/src/Makefile identical
	@rc=0; first=""; for d in labs/*/; do d=$${d%/}; \
	  grep -qE '^telemetry: false$$' $$d/lab.yaml || { echo "FAIL: $$d/lab.yaml needs 'telemetry: false'"; rc=1; }; \
	  awk '/^  [a-z]/ {d = ($$1 == "defaults:")} d && /^    kind: linux$$/ {ok=1} END {exit !ok}' $$d/*.clab.yml \
	    || { echo "FAIL: $$d topology needs topology.defaults.kind: linux"; rc=1; }; \
	  m=$$d/files/src/Makefile; if [ -f $$m ]; then [ -n "$$first" ] || first=$$m; \
	    cmp "$$first" $$m || { echo "FAIL: $$m differs from $$first"; rc=1; }; fi; \
	done; exit $$rc

sync-rules: ## Copy teacher/session-rules.md into every labs/*/teacher.md
	$(RUN) $(TAR_IMAGE) sh scripts/sync-rules.sh

rules-check: ## Every labs/*/teacher.md carries the current session rules
	$(RUN) $(TAR_IMAGE) sh scripts/sync-rules.sh --check

validate: dev-mira ## core's own validation of every lab
	MIRA_LAB_HOME="$(LAB_HOME)/validate" $(MIRA) course add ./
	MIRA_LAB_HOME="$(LAB_HOME)/validate" $(MIRA) course check .

dev-mira: $(MIRA) ## Download mira into .dev/ (checksum verified)

$(MIRA):
	mkdir -p .dev/dl
	cd .dev/dl && curl -fsSL -o $(MIRA_TGZ) $(MIRA_URL)/$(MIRA_TGZ) \
	  && curl -fsSL -o checksums.txt $(MIRA_URL)/checksums.txt \
	  && grep ' $(MIRA_TGZ)$$' checksums.txt | shasum -a 256 -c - \
	  && tar -xzf $(MIRA_TGZ) mira && mv mira ../mira

image: ## Build the node image and put it where labs run (controller only)
	$(DOCKER) build -t $(IMAGE):$(VERSION) images/node
	@if [ "$(DOCKER)" != "$(LAB_DOCKER)" ]; then echo "load into: $(LAB_DOCKER)"; \
	  $(DOCKER) save $(IMAGE):$(VERSION) | $(LAB_DOCKER) load; fi

image-smoke: ## Smoke test the node image where labs run
	$(LAB_DOCKER) run --rm -i --privileged $(IMAGE):$(VERSION) sh -s < images/node/smoke.sh

course.tar.gz: ## Package the course
	$(RUN) -e SOURCE_DATE_EPOCH=$(shell git log -1 --format=%ct) $(TAR_IMAGE) sh -c \
	  'tar --sort=name --owner=0 --group=0 --numeric-owner --mtime=@$$SOURCE_DATE_EPOCH --exclude=.DS_Store -czf course.tar.gz course.yaml labs $(wildcard teacher) LICENSE README.md'

verify: dev-mira ## Replay every lab (start, check, solution, check, destroy)
	MIRA_LAB_HOME="$(LAB_HOME)" $(MIRA) course add ./
	MIRA_LAB_HOME="$(LAB_HOME)" MIRA_DOCKER_CONTEXT=$(LAB_CONTEXT) $(MIRA) lab verify --all --course network --verbose

clean: ## Remove the dev home and the packaged course
	rm -f course.tar.gz course.tar.gz.sha256
	rm -r -f .dev/home
