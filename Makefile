# palewi.re Makefile

LOCAL_ENV_FILE := $(CURDIR)/.env

# CI and explicit environment files take precedence over the local template.
ifeq ($(filter 1 true,$(UV_NO_ENV_FILE)),)
ifeq ($(UV_ENV_FILE),)
ifneq ($(wildcard $(LOCAL_ENV_FILE)),)
export UV_ENV_FILE := $(LOCAL_ENV_FILE)
else
export UV_NO_ENV_FILE := 1
endif
endif
endif

HOMEBREW_BIN := $(shell for path in /opt/homebrew/bin /usr/local/bin; do test -x "$$path/brew" && { printf '%s' "$$path"; break; }; done)
export PATH := $(HOME)/.local/bin:$(HOME)/.npm-global/bin:$(HOME)/.volta/bin:$(HOME)/.asdf/shims:$(HOME)/.fnm/current/bin:$(HOMEBREW_BIN):$(PATH)

WORKER_DIR := workers/mastodon-well-known-proxy
WORKER_CANARY_NAME := palewire-mastodon-well-known-proxy-canary
LEGACY_WORKER_DIR := workers/legacy-redirects
LEGACY_WORKER_CANARY_NAME := palewire-legacy-redirects-canary
STATIC_WORKER_DIR := workers/static-site
REVERSE_PROXY_WORKER_DIR := workers/reverse-proxy
TALK_ASSET_DIR := talks
ACCESSIBILITY_DIR := tools/accessibility

.PHONY: accessibility-dependencies
.PHONY: help bootstrap ci-bootstrap check-tools worker-dependencies check-cf cloudflare-check install hooks dotenv bake check-built-site serve new-post a11y check test lint typecheck suppression-check django-check fmt archive-clips check-clip-archives preservation-inventory preservation-review media-archive-inventory media-archive-backup media-archive-verify media-archive-r2-sync media-archive-r2-verify media-archive-r2-recover static-worker-test static-worker-validate static-worker-preview-deploy static-worker-deploy static-worker-verify worker-test worker-validate worker-canary-deploy worker-verify-canary worker-delete-canary worker-same-zone-canary-deploy worker-attach-same-zone-canary worker-route-plan worker-attach-routes worker-verify-production worker-detach-routes worker-delete reverse-proxy-worker-test reverse-proxy-worker-validate reverse-proxy-worker-deploy reverse-proxy-worker-verify legacy-worker-test legacy-worker-validate legacy-worker-canary-deploy legacy-worker-delete legacy-worker-same-zone-canary-deploy legacy-worker-attach-same-zone-canary legacy-worker-verify-same-zone-canary legacy-worker-delete-same-zone-canary legacy-worker-route-plan legacy-worker-attach-routes legacy-worker-verify-production legacy-worker-detach-routes legacy-worker-delete


.PHONY: preservation-inventory report-built-site-quality
.PHONY: site-archive-discover site-archive-verify site-archive-capture site-archive-sync site-archive-report

# Use uv's parser instead of sourcing a dotenv file in the shell.
define run-with-dotenv
if test -n "$${UV_ENV_FILE:-}" && test "$${UV_NO_ENV_FILE:-}" != "1" && test "$${UV_NO_ENV_FILE:-}" != "true"; then \
	env_file="$$UV_ENV_FILE"; \
	case "$$env_file" in /*) ;; *) env_file="$(CURDIR)/$$env_file" ;; esac; \
	"$$(command -v uv)" run --env-file "$$env_file" -- $(1); \
else \
	$(1); \
fi
endef

define run-cf
$(call run-with-dotenv,npm exec -- cf $(1))
endef

help:
	@echo "Available targets:"
	@echo "  bootstrap  Check developer tools, then prepare dependencies and hooks"
	@echo "  ci-bootstrap  Prepare dependencies for CI"
	@echo "  dotenv  Create .env from .env.example without overwriting it"
	@echo "  check-tools  Confirm uv, Node.js, and npm are available"
	@echo "  check-cf  Confirm the locked static-site cf CLI is available"
	@echo "  cloudflare-check  Verify Cloudflare authentication"
	@echo "  install    Install Python and talk dependencies without changing Git hooks"
	@echo "  worker-dependencies  Install locked dependencies for all Workers"
	@echo "  hooks      Install pre-commit hooks"
	@echo "  bake       Build and quality-check static site files in dist/"
	@echo "  check-built-site  Check an existing dist/ build without network access"
	@echo "  report-built-site-quality  List documented and new issues in an existing dist/ build"
	@echo "  serve      Start the development server"
	@echo "  new-post  Create a public post interactively"
	@echo "  accessibility-dependencies  Install locked accessibility tools and their browser"
	@echo "  a11y       Run pa11y against a running local server (PORT=...)"
	@echo "  check      Run the same lint, type, Django, and test checks as CI"
	@echo "  test       Run tests only"
	@echo "  lint       Run Ruff linter and format check"
	@echo "  typecheck  Run ty static type analysis"
	@echo "  suppression-check  Fail if lint or type-check suppressions grew past the baseline"
	@echo "  fmt        Auto-format with Ruff"
	@echo "  archive-clips  Archive clip URLs missing Wayback metadata"
	@echo "  check-clip-archives  Confirm every clip has Wayback metadata"
	@echo "  site-archive-discover  Discover public pages from dist/ and live site links"
	@echo "  site-archive-verify  Look up existing Wayback snapshots without captures"
	@echo "  site-archive-capture  Request captures for pages confirmed missing"
	@echo "  site-archive-sync  Discover, check, and capture a resumable page batch"
	@echo "  site-archive-report  Show saved page archive coverage without network access"
	@echo "  preservation-inventory  Report page and media preservation state without network access"
	@echo "  preservation-review  Reject new unreviewed external preservation gaps"
	@echo "  media-archive-inventory  List discovered talk/post media without downloading anything"
	@echo "  media-archive-backup  Back up pending media to ARCHIVE_ROOT (or MEDIA_ARCHIVE_PATH)"
	@echo "  media-archive-verify  Recompute checksums of already-archived media, offline"
	@echo "  media-archive-r2-sync  Replicate an external archive to private R2"
	@echo "  media-archive-r2-verify  Compare local archive checksums to private R2"
	@echo "  media-archive-r2-recover  Restore one selected media file from private R2"
	@echo "  static-worker-test  Run the static site Worker tests"
	@echo "  static-worker-validate  Validate the static site Worker without deploying"
	@echo "  static-worker-preview-deploy  Deploy a route-free static-site preview after confirmation"
	@echo "  static-worker-deploy  Deploy the static site Worker and its production routes after confirmation"
	@echo "  static-worker-verify  Verify the static site Worker deployment"
	@echo "  worker-test  Install locked Worker dependencies and run Worker tests"
	@echo "  worker-validate  Type-check and dry-run the Worker without deploying"
	@echo "  worker-canary-deploy  Deploy a route-free Worker canary after explicit confirmation"
	@echo "  worker-verify-canary  Confirm a canary URL served all Worker endpoints"
	@echo "  worker-delete-canary  Delete the canary Worker after explicit confirmation"
	@echo "  worker-same-zone-canary-deploy  Deploy a route-free, same-zone canary Worker"
	@echo "  worker-attach-same-zone-canary  Attach the guarded same-zone canary route"
	@echo "  worker-verify-same-zone-canary  Confirm the same-zone canary marker and NodeInfo"
	@echo "  worker-delete-same-zone-canary  Delete the same-zone canary and its route"
	@echo "  worker-attach-routes  Attach production routes after explicit confirmation"
	@echo "  worker-verify-production  Confirm production served all Worker endpoints"
	@echo "  worker-detach-routes  Delete the Worker to detach its routes after explicit confirmation"
	@echo "  worker-delete  Delete the Worker and any attached routes after explicit confirmation"
	@echo "  reverse-proxy-worker-test  Install locked docs proxy Worker dependencies and run Worker tests"
	@echo "  reverse-proxy-worker-validate  Type-check, startup-check, and dry-run the docs proxy Worker"
	@echo "  reverse-proxy-worker-deploy  Deploy the docs proxy Worker and its routes after confirmation"
	@echo "  reverse-proxy-worker-verify  Check that every documentation site is up"
	@echo "  legacy-worker-test  Install locked redirect Worker dependencies and run Worker tests"
	@echo "  legacy-worker-validate  Type-check, startup-check, and dry-run the redirect Worker"
	@echo "  legacy-worker-canary-deploy  Deploy a route-free redirect Worker canary after confirmation"
	@echo "  legacy-worker-same-zone-canary-deploy  Deploy a harmless same-zone redirect Worker canary"
	@echo "  legacy-worker-attach-same-zone-canary  Attach the harmless canary path after confirmation"
	@echo "  legacy-worker-verify-same-zone-canary  Confirm the same-zone canary marker"
	@echo "  legacy-worker-route-plan  Print the narrow production redirect route plan"
	@echo "  legacy-worker-attach-routes  Attach production redirect routes after confirmation"
	@echo "  legacy-worker-verify-production  Verify all redirects and adjacent untouched paths"
	@echo "  legacy-worker-detach-routes  Delete the redirect Worker and detach routes after confirmation"

install:
	@"$$(command -v uv)" sync --locked --group dev
	npm --prefix "$(TALK_ASSET_DIR)" ci --ignore-scripts --no-audit --no-fund

hooks:
	@"$$(command -v uv)" run pre-commit install

check-tools:
	@command -v uv > /dev/null || { echo "uv is required. Install it from https://docs.astral.sh/uv/getting-started/installation/" >&2; exit 1; }
	@command -v node > /dev/null || { echo "Node.js 24.22 or later in the Node 24 series is required. Install it from https://nodejs.org/" >&2; exit 1; }
	@command -v npm > /dev/null || { echo "npm is required. Install Node.js 24.22 or later from https://nodejs.org/" >&2; exit 1; }
	@node -e 'const [major, minor] = process.versions.node.split(".").map(Number); if (major !== 24 || minor < 22) { console.error("Node.js 24.22 or later in the Node 24 series is required."); process.exit(1); }'

worker-dependencies:
	@for directory in "$(WORKER_DIR)" "$(LEGACY_WORKER_DIR)" "$(STATIC_WORKER_DIR)" "$(REVERSE_PROXY_WORKER_DIR)"; do \
		npm --prefix "$$directory" ci --ignore-scripts --no-audit --no-fund || exit $$?; \
	done

check-cf:
	@test -x "$(STATIC_WORKER_DIR)/node_modules/.bin/cf" || { echo "Run make bootstrap to install the locked Worker dependencies." >&2; exit 1; }
	@cd "$(STATIC_WORKER_DIR)" && node_modules/.bin/cf --version

cloudflare-check: check-cf
	@cd "$(STATIC_WORKER_DIR)" && { \
		identity_file="$$(mktemp)" || exit 1; \
		trap 'rm -f "$$identity_file"' EXIT; \
		$(call run-cf,auth whoami) > "$$identity_file" || { echo "Cloudflare authentication check failed: cf auth whoami exited unsuccessfully. Run 'npm exec -- cf auth login' in $(STATIC_WORKER_DIR) or set CLOUDFLARE_API_TOKEN." >&2; exit 1; }; \
		node "$(CURDIR)/scripts/verify-cloudflare-identity.mjs" < "$$identity_file"; \
	}

accessibility-dependencies:
	npm --prefix "$(ACCESSIBILITY_DIR)" ci --no-audit --no-fund

bootstrap: check-tools dotenv install worker-dependencies accessibility-dependencies hooks

ci-bootstrap: install

dotenv:
	@if test ! -e "$(LOCAL_ENV_FILE)" && test ! -L "$(LOCAL_ENV_FILE)"; then \
		cp .env.example "$(LOCAL_ENV_FILE)"; \
		echo "Created .env from .env.example. Add only the values you need."; \
	fi

bake:
	npm --prefix "$(TALK_ASSET_DIR)" run build
	@"$$(command -v uv)" run python manage.py build
	@$(MAKE) --no-print-directory check-built-site

check-built-site:
	@"$$(command -v uv)" run python -m scripts.check_built_site

report-built-site-quality:
	@"$$(command -v uv)" run python -m scripts.check_built_site --report-known

serve:
	@"$$(command -v uv)" run python -m scripts.worktree serve

new-post:
	@"$$(command -v uv)" run python -m scripts.new_post

a11y:
	@test -n "$(PORT)" || { echo "Set PORT to the port printed by make serve." >&2; exit 1; }
	@test -x "$(ACCESSIBILITY_DIR)/node_modules/.bin/pa11y-ci" || { echo "Run make accessibility-dependencies to install the locked accessibility tools." >&2; exit 1; }
	@set -e; \
	config="$$(mktemp)"; \
	trap 'rm -f "$$config"' EXIT; \
	sed "s/127.0.0.1:8000/127.0.0.1:$(PORT)/g" .pa11yci.json > "$$config"; \
	npm --prefix "$(ACCESSIBILITY_DIR)" run check -- --config "$$config"

check: lint typecheck suppression-check django-check check-clip-archives preservation-review test bake

suppression-check:
	@"$$(command -v uv)" run python scripts/check_suppression_inventory.py

test:
	@env -u MEDIA_ARCHIVE_PATH "$$(command -v uv)" run --no-env-file pytest tests/

lint:
	@"$$(command -v uv)" run ruff check .
	@"$$(command -v uv)" run ruff format --check .

typecheck:
	@"$$(command -v uv)" run ty check .

django-check:
	@"$$(command -v uv)" run python manage.py check

fmt:
	@"$$(command -v uv)" run ruff check --fix .
	@"$$(command -v uv)" run ruff format .

archive-clips:
	@"$$(command -v uv)" run python -m scripts.archive_clips archive

check-clip-archives:
	@"$$(command -v uv)" run python -m scripts.archive_clips check

site-archive-discover:
	@"$$(command -v uv)" run python -m scripts.site_archive discover

site-archive-verify:
	@"$$(command -v uv)" run python -m scripts.site_archive verify

site-archive-capture:
	@"$$(command -v uv)" run python -m scripts.site_archive capture

site-archive-sync:
	@"$$(command -v uv)" run python -m scripts.site_archive sync

site-archive-report:
	@"$$(command -v uv)" run python -m scripts.site_archive report

preservation-inventory:
	@"$$(command -v uv)" run python -m scripts.preservation_inventory $(if $(ARCHIVE_ROOT),--archive-root "$(ARCHIVE_ROOT)",)

preservation-review:
	@set -e; \
	inventory="$$(mktemp)"; \
	trap 'rm -f "$$inventory"' EXIT; \
	env -u MEDIA_ARCHIVE_PATH UV_NO_ENV_FILE=1 "$$(command -v uv)" run python -m scripts.preservation_inventory --json-output "$$inventory" --max-gaps 0; \
	"$$(command -v uv)" run python -m scripts.preservation_review --inventory "$$inventory"

media-archive-inventory:
	@"$$(command -v uv)" run python -m scripts.media_archive inventory

media-archive-backup:
	@test -n "$$ARCHIVE_ROOT$$MEDIA_ARCHIVE_PATH" || { echo "Set ARCHIVE_ROOT=/path/outside/repo (or export MEDIA_ARCHIVE_PATH) to a directory outside this repository." >&2; exit 1; }
	@"$$(command -v uv)" run python -m scripts.media_archive backup $(if $(ARCHIVE_ROOT),--archive-root "$(ARCHIVE_ROOT)",)

media-archive-verify:
	@test -n "$$ARCHIVE_ROOT$$MEDIA_ARCHIVE_PATH" || { echo "Set ARCHIVE_ROOT=/path/outside/repo (or export MEDIA_ARCHIVE_PATH) to a directory outside this repository." >&2; exit 1; }
	@"$$(command -v uv)" run python -m scripts.media_archive verify $(if $(ARCHIVE_ROOT),--archive-root "$(ARCHIVE_ROOT)",)

media-archive-r2-sync:
	@test -n "$$ARCHIVE_ROOT$$MEDIA_ARCHIVE_PATH" || { echo "Set ARCHIVE_ROOT=/path/outside/repo (or export MEDIA_ARCHIVE_PATH) to a directory outside this repository." >&2; exit 1; }
	@"$$(command -v uv)" run python -m scripts.media_archive r2-sync $(if $(ARCHIVE_ROOT),--archive-root "$(ARCHIVE_ROOT)",)

media-archive-r2-verify:
	@test -n "$$ARCHIVE_ROOT$$MEDIA_ARCHIVE_PATH" || { echo "Set ARCHIVE_ROOT=/path/outside/repo (or export MEDIA_ARCHIVE_PATH) to a directory outside this repository." >&2; exit 1; }
	@"$$(command -v uv)" run python -m scripts.media_archive r2-verify $(if $(ARCHIVE_ROOT),--archive-root "$(ARCHIVE_ROOT)",)

media-archive-r2-recover:
	@test -n "$$ARCHIVE_ROOT$$MEDIA_ARCHIVE_PATH" || { echo "Set ARCHIVE_ROOT=/path/outside/repo (or export MEDIA_ARCHIVE_PATH) to a directory outside this repository." >&2; exit 1; }
	@test -n "$$OUTPUT_FILENAME" || { echo "Set OUTPUT_FILENAME to the relative media filename from manifest.json." >&2; exit 1; }
	@test -n "$$DESTINATION" || { echo "Set DESTINATION to an external file path for the recovered media." >&2; exit 1; }
	@"$$(command -v uv)" run python -m scripts.media_archive r2-recover $(if $(ARCHIVE_ROOT),--archive-root "$(ARCHIVE_ROOT)",) --output-filename "$$OUTPUT_FILENAME" --destination "$$DESTINATION"

static-worker-test: bake
	npm --prefix "$(STATIC_WORKER_DIR)" ci --ignore-scripts --no-audit --no-fund
	npm --prefix "$(STATIC_WORKER_DIR)" run test

static-worker-validate: bake
	npm --prefix "$(STATIC_WORKER_DIR)" ci --ignore-scripts --no-audit --no-fund
	npm --prefix "$(STATIC_WORKER_DIR)" run validate

static-worker-preview-deploy: bake
	@test "$$CONFIRM_STATIC_WORKER_PREVIEW_DEPLOY" = "1" || { echo "Set CONFIRM_STATIC_WORKER_PREVIEW_DEPLOY=1 after make static-worker-validate passes." >&2; exit 1; }
	npm --prefix "$(STATIC_WORKER_DIR)" ci --ignore-scripts --no-audit --no-fund
	cd "$(STATIC_WORKER_DIR)" && $(call run-cf,deploy --mode preview --no-provision)

static-worker-deploy: bake
	@test "$$CONFIRM_STATIC_WORKER_DEPLOY" = "1" || { echo "Set CONFIRM_STATIC_WORKER_DEPLOY=1 after preview verification passes." >&2; exit 1; }
	npm --prefix "$(STATIC_WORKER_DIR)" ci --ignore-scripts --no-audit --no-fund
	cd "$(STATIC_WORKER_DIR)" && $(call run-cf,deploy --mode production --no-provision)

static-worker-verify:
	@BASE_URL="$${BASE_URL:?Set BASE_URL to the static site URL.}" scripts/verify-static-site.sh

worker-test:
	npm --prefix "$(WORKER_DIR)" ci --ignore-scripts --no-audit --no-fund
	npm --prefix "$(WORKER_DIR)" run test

worker-validate:
	npm --prefix "$(WORKER_DIR)" ci --ignore-scripts --no-audit --no-fund
	npm --prefix "$(WORKER_DIR)" run validate

worker-canary-deploy:
	@test "$$CONFIRM_WORKER_CANARY_DEPLOY" = "1" || { echo "Set CONFIRM_WORKER_CANARY_DEPLOY=1 after running make worker-validate." >&2; exit 1; }
	npm --prefix "$(WORKER_DIR)" ci --ignore-scripts --no-audit --no-fund
	cd "$(WORKER_DIR)" && $(call run-cf,deploy --mode startup-canary --no-provision)

worker-verify-canary:
	@BASE_URL="$${BASE_URL:?Set BASE_URL to the workers.dev or preview URL printed by worker-canary-deploy.}" scripts/verify-worker-endpoints.sh

worker-delete-canary:
	@test "$$CONFIRM_WORKER_DELETE_CANARY" = "1" || { echo "Set CONFIRM_WORKER_DELETE_CANARY=1 to delete the route-free canary Worker." >&2; exit 1; }
	npm --prefix "$(WORKER_DIR)" ci --ignore-scripts --no-audit --no-fund
	cd "$(WORKER_DIR)" && $(call run-cf,workers delete "$(WORKER_CANARY_NAME)" --force)

worker-same-zone-canary-deploy:
	@test "$$CONFIRM_WORKER_SAME_ZONE_CANARY_DEPLOY" = "1" || { echo "Set CONFIRM_WORKER_SAME_ZONE_CANARY_DEPLOY=1 after make worker-validate passes." >&2; exit 1; }
	npm --prefix "$(WORKER_DIR)" ci --ignore-scripts --no-audit --no-fund
	cd "$(WORKER_DIR)" && $(call run-cf,deploy --mode same-zone-canary --no-provision)

worker-attach-same-zone-canary:
	@test "$$CONFIRM_WORKER_ATTACH_SAME_ZONE_CANARY" = "1" || { echo "Set CONFIRM_WORKER_ATTACH_SAME_ZONE_CANARY=1 after the route-free same-zone canary deploy passes." >&2; exit 1; }
	npm --prefix "$(WORKER_DIR)" ci --ignore-scripts --no-audit --no-fund
	cd "$(WORKER_DIR)" && $(call run-cf,deploy --mode same-zone-canary-route --no-provision)

worker-verify-same-zone-canary:
	@BASE_URL="$${BASE_URL:-https://palewi.re}" scripts/verify-worker-same-zone-canary.sh

worker-delete-same-zone-canary:
	@test "$$CONFIRM_WORKER_DELETE_SAME_ZONE_CANARY" = "1" || { echo "Set CONFIRM_WORKER_DELETE_SAME_ZONE_CANARY=1 to delete the same-zone canary and detach its route." >&2; exit 1; }
	npm --prefix "$(WORKER_DIR)" ci --ignore-scripts --no-audit --no-fund
	cd "$(WORKER_DIR)" && $(call run-cf,workers delete palewire-mastodon-well-known-proxy-same-zone-canary --force)

worker-route-plan:
	@npm --prefix "$(WORKER_DIR)" run --silent routes:plan

worker-attach-routes:
	@test "$$CONFIRM_WORKER_ATTACH_ROUTES" = "1" || { echo "Set CONFIRM_WORKER_ATTACH_ROUTES=1 only after same-zone canary verification and cleanup pass." >&2; exit 1; }
	npm --prefix "$(WORKER_DIR)" ci --ignore-scripts --no-audit --no-fund
	cd "$(WORKER_DIR)" && $(call run-cf,deploy --mode production-routes --no-provision)

worker-verify-production:
	@scripts/verify-worker-endpoints.sh

worker-detach-routes:
	@test "$$CONFIRM_WORKER_DETACH_ROUTES" = "1" || { echo "Set CONFIRM_WORKER_DETACH_ROUTES=1 to delete the Worker and detach its routes." >&2; exit 1; }
	npm --prefix "$(WORKER_DIR)" ci --ignore-scripts --no-audit --no-fund
	cd "$(WORKER_DIR)" && $(call run-cf,workers delete palewire-mastodon-well-known-proxy --force)

worker-delete:
	@test "$$CONFIRM_WORKER_DELETE" = "1" || { echo "Set CONFIRM_WORKER_DELETE=1 to delete the Worker and any attached routes." >&2; exit 1; }
	npm --prefix "$(WORKER_DIR)" ci --ignore-scripts --no-audit --no-fund
	cd "$(WORKER_DIR)" && $(call run-cf,workers delete palewire-mastodon-well-known-proxy --force)

reverse-proxy-worker-test:
	npm --prefix "$(REVERSE_PROXY_WORKER_DIR)" ci --ignore-scripts --no-audit --no-fund
	npm --prefix "$(REVERSE_PROXY_WORKER_DIR)" run test

reverse-proxy-worker-validate:
	npm --prefix "$(REVERSE_PROXY_WORKER_DIR)" ci --ignore-scripts --no-audit --no-fund
	npm --prefix "$(REVERSE_PROXY_WORKER_DIR)" run validate

reverse-proxy-worker-deploy:
	@test "$$CONFIRM_REVERSE_PROXY_WORKER_DEPLOY" = "1" || { echo "Set CONFIRM_REVERSE_PROXY_WORKER_DEPLOY=1 after make reverse-proxy-worker-validate passes and the route list matches Cloudflare." >&2; exit 1; }
	npm --prefix "$(REVERSE_PROXY_WORKER_DIR)" ci --ignore-scripts --no-audit --no-fund
	cd "$(REVERSE_PROXY_WORKER_DIR)" && $(call run-cf,deploy --mode production --no-provision)

reverse-proxy-worker-verify:
	@"$$(command -v uv)" run python -m scripts.verify_docs_sites

legacy-worker-test:
	npm --prefix "$(LEGACY_WORKER_DIR)" ci --ignore-scripts --no-audit --no-fund
	npm --prefix "$(LEGACY_WORKER_DIR)" run test

legacy-worker-validate:
	npm --prefix "$(LEGACY_WORKER_DIR)" ci --ignore-scripts --no-audit --no-fund
	npm --prefix "$(LEGACY_WORKER_DIR)" run validate

legacy-worker-canary-deploy:
	@test "$$CONFIRM_LEGACY_WORKER_CANARY_DEPLOY" = "1" || { echo "Set CONFIRM_LEGACY_WORKER_CANARY_DEPLOY=1 after make legacy-worker-validate." >&2; exit 1; }
	npm --prefix "$(LEGACY_WORKER_DIR)" ci --ignore-scripts --no-audit --no-fund
	cd "$(LEGACY_WORKER_DIR)" && $(call run-cf,deploy --mode startup-canary --no-provision)

legacy-worker-delete-canary:
	@test "$$CONFIRM_LEGACY_WORKER_DELETE_CANARY" = "1" || { echo "Set CONFIRM_LEGACY_WORKER_DELETE_CANARY=1 to delete the route-free canary Worker." >&2; exit 1; }
	npm --prefix "$(LEGACY_WORKER_DIR)" ci --ignore-scripts --no-audit --no-fund
	cd "$(LEGACY_WORKER_DIR)" && $(call run-cf,workers delete "$(LEGACY_WORKER_CANARY_NAME)" --force)

legacy-worker-same-zone-canary-deploy:
	@test "$$CONFIRM_LEGACY_WORKER_SAME_ZONE_CANARY_DEPLOY" = "1" || { echo "Set CONFIRM_LEGACY_WORKER_SAME_ZONE_CANARY_DEPLOY=1 after make legacy-worker-validate passes." >&2; exit 1; }
	npm --prefix "$(LEGACY_WORKER_DIR)" ci --ignore-scripts --no-audit --no-fund
	cd "$(LEGACY_WORKER_DIR)" && $(call run-cf,deploy --mode same-zone-canary --no-provision)

legacy-worker-attach-same-zone-canary:
	@test "$$CONFIRM_LEGACY_WORKER_ATTACH_SAME_ZONE_CANARY" = "1" || { echo "Set CONFIRM_LEGACY_WORKER_ATTACH_SAME_ZONE_CANARY=1 after the route-free same-zone canary deploy passes." >&2; exit 1; }
	npm --prefix "$(LEGACY_WORKER_DIR)" ci --ignore-scripts --no-audit --no-fund
	cd "$(LEGACY_WORKER_DIR)" && $(call run-cf,deploy --mode same-zone-canary-route --no-provision)

legacy-worker-verify-same-zone-canary:
	@BASE_URL="$${BASE_URL:-https://palewi.re}" scripts/verify-legacy-redirect-canary.sh

legacy-worker-delete-same-zone-canary:
	@test "$$CONFIRM_LEGACY_WORKER_DELETE_SAME_ZONE_CANARY" = "1" || { echo "Set CONFIRM_LEGACY_WORKER_DELETE_SAME_ZONE_CANARY=1 to delete the same-zone canary and detach its route." >&2; exit 1; }
	npm --prefix "$(LEGACY_WORKER_DIR)" ci --ignore-scripts --no-audit --no-fund
	cd "$(LEGACY_WORKER_DIR)" && $(call run-cf,workers delete palewire-legacy-redirects-same-zone-canary --force)

legacy-worker-route-plan:
	@uv run python -c 'from project.redirect_manifest import RULES, cloudflare_route_plan; print(" ".join(f"--route {route}" for route in cloudflare_route_plan(RULES)))'

legacy-worker-attach-routes:
	@test "$$CONFIRM_LEGACY_WORKER_ATTACH_ROUTES" = "1" || { echo "Set CONFIRM_LEGACY_WORKER_ATTACH_ROUTES=1 only after same-zone canary verification and cleanup pass." >&2; exit 1; }
	npm --prefix "$(LEGACY_WORKER_DIR)" ci --ignore-scripts --no-audit --no-fund
	cd "$(LEGACY_WORKER_DIR)" && $(call run-cf,deploy --mode production-routes --no-provision)

legacy-worker-verify-production:
	@scripts/verify-legacy-redirects.sh

legacy-worker-detach-routes:
	@test "$$CONFIRM_LEGACY_WORKER_DETACH_ROUTES" = "1" || { echo "Set CONFIRM_LEGACY_WORKER_DETACH_ROUTES=1 to delete the Worker and detach its routes." >&2; exit 1; }
	npm --prefix "$(LEGACY_WORKER_DIR)" ci --ignore-scripts --no-audit --no-fund
	cd "$(LEGACY_WORKER_DIR)" && $(call run-cf,workers delete palewire-legacy-redirects --force)

legacy-worker-delete:
	@test "$$CONFIRM_LEGACY_WORKER_DELETE" = "1" || { echo "Set CONFIRM_LEGACY_WORKER_DELETE=1 to delete the Worker and any attached routes." >&2; exit 1; }
	npm --prefix "$(LEGACY_WORKER_DIR)" ci --ignore-scripts --no-audit --no-fund
	cd "$(LEGACY_WORKER_DIR)" && $(call run-cf,workers delete palewire-legacy-redirects --force)
