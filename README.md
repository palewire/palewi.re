# palewi.re

Ben Welsh's personal site — a Django blog and portfolio at [palewi.re](https://palewi.re).

## Requirements

- Python 3.12
- [uv](https://docs.astral.sh/uv/) for package management
- Node.js 24.22 or later in the Node 24 series for Worker and accessibility checks

## Setup

```bash
# Clone
git clone https://github.com/palewire/palewi.re.git
cd palewi.re

# Install dependencies and hooks
make bootstrap

# Start server
make serve
```

`make bootstrap` checks these commands before it installs anything. For its
commands, it also adds common user installation paths including
`$HOME/.local/bin`, npm's user directory, Volta, asdf, fnm, and a detected
Homebrew bin directory. It installs the locked Python, talk, Worker, and
accessibility dependencies and hooks; no globally installed Cloudflare CLI is
required. It does not authenticate with Cloudflare. When `.env` is missing, it creates an ignored copy from `.env.example`. Uncomment
and fill only the settings you need. Existing `.env` files, including worktree
symlinks, are never changed.

### CSS design tokens

`coltrane/static/styles.css` holds the small, semantic layer for shared
colors, typography, spacing, borders, and layout values. The current design
has no shared shadow values.

To reproduce a visual comparison, capture `/who-is-ben-welsh/`, `/posts/`, a
post detail page, `/clips/`, `/apps/`, `/code/`, `/guides/`, and `/talks/` at
1440x1000 and 390x844 with device scale factor 1 after `document.fonts.ready`,
then compare decoded pixels. Exclude dynamic third-party embeds, such as
SoundCloud, from both captures.

Open the URL printed by the server. Linked Git worktrees automatically use
available local ports, so multiple agents can run the site at the same time.

## Local environment

`.env.example` lists the optional local settings. `make` passes its ignored
root `.env` to `uv` commands when it exists. Values already set in your shell
take precedence. An explicit relative `UV_ENV_FILE` resolves from the
repository root even when a Worker command changes directories. Absolute paths
remain unchanged. CI sets `UV_NO_ENV_FILE=1`, so it never loads local settings.

| Variable | Description |
|----------|-------------|
| `SECRET_KEY` | Django secret key for local development and checks |
| `DEBUG` | Set `false` to disable debug output |
| `ALLOWED_HOSTS` | Comma-separated hosts accepted by Django |
| `STATIC_MANIFEST` | Set `true` to build Django's hashed static manifest |
| `SOURCE_VERSION` | Commit identifier displayed in the site metadata |
| `SAVEPAGENOW_ACCESS_KEY` | Internet Archive access key used by `make archive-clips` |
| `SAVEPAGENOW_SECRET_KEY` | Internet Archive secret key used by `make archive-clips` |
| `MEDIA_ARCHIVE_PATH` | Directory outside the repo where media and its manifest are stored |
| `SSL_CERT_FILE` | Readable PEM CA bundle for verified media archive downloads |
| `R2_ACCOUNT_ID` | Cloudflare account ID used by the manual private R2 media replica |
| `R2_ACCESS_KEY_ID` | Bucket-scoped R2 S3 access key |
| `R2_SECRET_ACCESS_KEY` | Bucket-scoped R2 S3 secret |
| `MEDIA_ARCHIVE_R2_BUCKET` | Private R2 bucket name; defaults to `palewire-media-archive` |
| `R2_ENDPOINT_URL` | Optional R2 endpoint for jurisdiction-specific storage |
| `CLOUDFLARE_API_TOKEN` | Cloudflare API token for non-interactive local commands |
| `CLOUDFLARE_ACCOUNT_ID` | Cloudflare account ID for explicitly authorized Worker deployments |

## Quality gate

Run the complete quality gate before opening a pull request:

```bash
make check
```

This runs Ruff linting and formatting checks, ty static analysis, Django's
system check, the full pytest suite, and a fresh static-site build. The build
checks generated pages without network access: same-site links and local
assets must exist, canonical URLs must be unique, every post must be in the
sitemap and the ten newest posts must be in the feed, and external HTTP(S)
URLs must be syntactically valid. Meaningful images need non-empty alt text;
the only decorative exemption is `alt=""` with `role="presentation"` or
`role="none"`. Run `make check-built-site` to repeat only the check against an
existing `dist/` build. The gate acknowledges exact, documented findings from
published legacy pages so it can block new regressions without rewriting old
content; `make report-built-site-quality` lists both those findings and any
new issue. Coverage measures application and maintenance source code (not
tests) and must be at least 90%, raised from 40%. The required CI Test job
also runs both locked Worker test targets and both Worker validation targets.

To auto-format code:

```bash
make fmt
```

### Accessibility checks

Start the local server with `make serve`, then use its printed port:

```bash
make a11y PORT=8000
```

The check uses `pa11y-ci` and its dependencies from the committed lockfile in
`tools/accessibility/`. Bootstrap installs them and downloads Puppeteer's
matching Chrome browser into its user cache. Existing checkouts can run
`make accessibility-dependencies` once to install the locked tools and browser.
CI uses the same install target and `make a11y` command.

## Tests

```bash
make test
```

Tests and local serving do not require PostgreSQL or `DATABASE_URL`.

## Content catalogs

`coltrane/content/docs.yaml` lists the documentation catalog. Each record
requires `title`, `type`, and a unique `url`; `description` is optional.
`repository_url` is optional machine-readable metadata for a verified canonical
source repository. When set, it must be a unique HTTP(S) URL. It is not
displayed on the docs page.

`coltrane/content/clips.yaml` stores a Wayback snapshot alongside each clip
URL. After adding or changing a clip, run:

```bash
make archive-clips
make check-clip-archives
```

The first command reuses an existing snapshot or creates one with the
`SAVEPAGENOW_ACCESS_KEY` and `SAVEPAGENOW_SECRET_KEY` environment variables.
It writes progress after every clip and supports resumable batches with
`uv run python -m scripts.archive_clips archive --limit 10`.

## Preservation inventory and policy

Use the combined, network-free report to review the public Wayback snapshots
and optional external media archive together:

```bash
# Without an archive root, media is clearly reported as untracked.
make preservation-inventory

# Join current sources with an external manifest.
ARCHIVE_ROOT=/absolute/path/outside/the/repo make preservation-inventory

# Save stable JSON for another local tool.
uv run python -m scripts.preservation_inventory \
  --archive-root /absolute/path/outside/the/repo \
  --json-output /tmp/preservation-inventory.json
```

The JSON has one sorted record per source URL, its content locations,
applicable methods, statuses, metadata, and action-specific gaps. It is
intended for local review and future maintenance tooling, not deployment or
CI. See [the preservation policy](docs/preservation.md) for status meanings,
safe maintenance, and recovery limits.

`make preservation-review` is the CI-safe gate for newly referenced external
content. It writes the inventory to a temporary file, compares it with the
reviewed `preservation-review-baseline.json`, and fails only for new gaps. It
does not need an archive root, credentials, a network connection, or a media
download. Its output names the exact clip, talk, or post location and the next
Wayback, local-backup, checksum, and private-R2 action.

## Site archive coverage

The separate site archive tool inventories public palewi.re pages, including
talk pages, hosted HTML decks, and same-site documentation. It checks Wayback
before requesting missing captures and saves partial progress between runs:

```bash
make bake
uv run python -m scripts.site_archive sync --lookup-only
make site-archive-report
```

The weekly **Site archive** workflow saves its manifest on the
`site-archive-data` branch without redeploying the site. Existing snapshots
are sufficient; it does not recapture pages just because they are old.
See [the site archive runbook](docs/site-archive.md) for credentials, manual
captures, incomplete discovery, and recovery. A page snapshot does not
guarantee that embedded media or interactive features have been preserved.

## Media archive (audio/video backup)

`scripts/media_archive/` finds every playable audio/video source referenced
by `coltrane/content/talks.yaml` and blog posts, then uses `yt-dlp` to save a
durable copy to a directory of your choosing, entirely **outside** this
repository (see issue #176). Read
[`.github/skills/archive-media/SKILL.md`](.github/skills/archive-media/SKILL.md)
for the full workflow. In short:

```bash
# 1. See what would be backed up. Network-free, no archive root needed.
make media-archive-inventory

# 2. Download pending media to your chosen external directory.
ARCHIVE_ROOT=/absolute/path/outside/the/repo make media-archive-backup

# 3. Offline checksum audit of what's already archived.
uv run python -m scripts.media_archive verify --archive-root /absolute/path/outside/the/repo
```

`--archive-root` (or the `MEDIA_ARCHIVE_PATH` environment variable) must
point outside this repository; the command refuses paths inside it. Runs are
idempotent and resumable, and a JSON manifest inside the archive root tracks
every source URL, checksum, size, and any failure so nothing is silently
dropped. `ffmpeg` is only needed for sources that require it (YouTube, Vimeo)
and is never installed automatically by `make bootstrap`.

### TLS trust bundles

When a network requires an enterprise root certificate, create a readable PEM
bundle that includes both the public roots and that enterprise root, then set
it before running the archive command:

```bash
export SSL_CERT_FILE=/path/to/combined-ca-bundle.pem
ARCHIVE_ROOT=/absolute/path/outside/the/repo make media-archive-backup
```

The archive tool honors a valid `SSL_CERT_FILE` while keeping TLS certificate
validation enabled. Never use a yt-dlp or other option that disables
certificate validation.

### Private R2 replica

The local archive remains the source of truth. A private R2 bucket is a manual,
offsite replica only: it has no public domain, Worker binding, CORS policy, or
scheduled sync. See [the R2 archive runbook](docs/media-archive-r2.md) for
bucket-scoped credentials, sync, remote verification, selected-file recovery,
and cost-aware maintenance.

## Blog post authoring

Public posts in `coltrane/content/posts/` are one `.md` file each. Git and a
merged pull request are the publishing workflow; do not add drafts or a status
field to this repository.

1. Create the post from its title and Los Angeles publication time. The command
   prompts directly for both values, so punctuation and dollar signs in titles
   are preserved. Supply the offset that applies at that local time (`-08:00`
   in standard time, `-07:00` in daylight time).

   ```bash
   make new-post
   ```

   The command creates `YYYY-MM-DD--slug.md`, generates the required front
   matter, checks for existing files, duplicate slugs, and duplicate public
   URLs, then prints the new path. It never overwrites a post. It rejects an
   invalid date, missing offset, or a time that is not valid in Los Angeles.
   For a scripted command, pass the values directly with shell-safe quoting:

   ```bash
   uv run python -m scripts.new_post --title 'Example post: $5' --published-at '2026-08-24T09:00:00-07:00'
   ```

2. Edit the new file. Keep the body as raw HTML, including any
   `<pre lang="...">` code blocks. The command's placeholder is deliberately
   raw HTML. `repr_image` and `wordpress_id` are optional legacy fields.

   Creating a post does not create external media or require preservation
   maintenance. If the post adds a playable audio or video URL, run
   `make preservation-review`, then follow the local backup, checksum, and
   private-R2 steps in [the preservation policy](docs/preservation.md). If a
   change adds or updates a clip URL, run `make archive-clips` and
   `make check-clip-archives`. `make check` runs the same review without
   failing on the documented historical recovery work.

3. Validate and preview the post locally.

   ```bash
   make check
   make serve
   # Open the printed URL, then visit /posts/ or the new post URL.
   make bake
   ```

4. Commit the new Markdown file, push the branch, and open a pull request.
   Merging that pull request to `main` publishes the post.

Only files in this directory are public. Drafts belong in a private workspace,
not this repository. `posts-manifest.json` is the checked-in public fingerprint
from the historical export; do not edit it for new posts.

## Deployment

Merges to `main` run the `deploy-static-site` CI job after Lint and Test pass.
It verifies a same-zone redirect canary, builds Django's static output in
`dist/`, deploys `workers/static-site`, attaches the generated
`workers/legacy-redirects` route plan, and verifies production. It then deploys
`workers/reverse-proxy` and checks every documentation site. The static
Worker serves `palewi.re` and `www.palewi.re`. Django is a build-time
publishing system; it does not serve the public site.

## Cloudflare access

Cloudflare access is limited to the non-destructive identity check:

```bash
make cloudflare-check
```

For local use, run `npm exec -- cf auth login` from `workers/static-site/`,
then run `make cloudflare-check` from the repository root. `make check-cf`
confirms the locked, project-local `cf` CLI is installed. The check runs
`cf auth whoami` and validates its JSON authentication and token-validity fields;
it does not need a `--json` flag or `CLOUDFLARE_ACCOUNT_ID`. In non-interactive
local use, set `CLOUDFLARE_API_TOKEN` in the ignored `.env` file or your shell.
Do not commit tokens. Cloud-agent and CI tokens belong in their configured
secrets, not a checked-out `.env`.

For a Copilot cloud-agent session, create a **user API token** with only
**User > User Details > Read** and **User > Memberships > Read**, then save it
as the `CLOUDFLARE_API_TOKEN` GitHub Copilot Agents secret. Restrict and expire
the token as your Cloudflare account allows. `cf auth whoami` does not need
`CLOUDFLARE_ACCOUNT_ID`, so do not add that secret or variable yet.

The cloud-agent setup and local bootstrap install the same locked Worker
dependencies. All four Workers use project-local `cf` 1.0.0-beta.26,
Vite 8.3.5, and `@cloudflare/vite-plugin` 2.0.0-beta.v.8; no global CLI install
or Wrangler runtime dependency is needed. Use `npm exec -- cf` for Worker
commands. This repository does not configure or deploy Cloudflare DNS, zones,
Pages, or Workers until a maintainer explicitly runs a deployment target.

### Static-site Worker

The static-site package uses the pinned Vite toolchain for development and
builds. `cloudflare.config.ts` owns its production and route-free preview modes;
`vite.config.ts` serves the baked `dist/` directory through `publicDir`.
R2 media, Worker-first asset handling, and the four domain routes are
preserved. See [the package guide](workers/static-site/README.md) for local
testing, validation, and guarded deployment commands.

### Documentation reverse proxy Worker

`workers/reverse-proxy/` holds the `reverse-proxy` Worker, which serves every
`palewi.re/docs/*` project site from the `palewire-docs` S3 website bucket. It
removes `/docs` from the start of the path, adds it back to redirects from the
bucket and allows cross-origin requests.

`workers/reverse-proxy/sites.json` is the master list of documentation sites.
Each name gets the route `palewi.re/docs/<name>*`. To add a site, add its name
there, in alphabetical order, and merge; a route added only in the Cloudflare
dashboard may be lost on the next deploy. A test fails if `docs.yaml` links to a
`palewi.re/docs/` site that is not listed.

Merges to `main` deploy the Worker and then request every listed site. The daily
smoke test repeats that check.

```bash
make reverse-proxy-worker-test
make reverse-proxy-worker-validate
make reverse-proxy-worker-verify
```

### Mastodon discovery Worker

`workers/mastodon-well-known-proxy/` is an isolated, locked Node project for a
Cloudflare Worker. It supports only these production routes:

- `palewi.re/.well-known/webfinger`
- `palewi.re/.well-known/host-meta`
- `palewi.re/.well-known/nodeinfo`

The static-site Worker serves all other public paths. The Worker accepts
only `GET` and `HEAD`, validates WebFinger resources for the `palewi.re`
domain, and proxies only to `https://mastodon.palewi.re` at the same approved
path. It does not follow upstream redirects. It uses a five-second upstream
timeout and a 1 MiB response limit, preserving safe caching and representation
headers. Responses include `X-Palewire-Discovery-Proxy: cloudflare-worker-v1`.
Django's static build does not produce these routes. Cloudflare must keep the
Worker attached to all three routes for federation discovery to work.

Cloudflare route matching includes query strings, so the explicit attach command
uses a terminal `*` for each route to serve WebFinger requests with
`?resource=...`. The Worker still accepts only the three exact paths and returns
`404` for a suffix such as `webfinger-extra`; the wildcard cannot reach the
upstream unless that path check succeeds.

All four Workers require Node.js 24.22 or later in the Node 24 series and pin
`cf` 1.0.0-beta.26, Vite 8.3.5, and `@cloudflare/vite-plugin`
2.0.0-beta.v.8. The `cf` CLI and Vite plugin are beta releases. Run the
project-local CLI with `npm exec -- cf` from a Worker directory. Authenticate
with `cf auth login`; the read-only identity check uses the same `cf` login.

`cloudflare.config.ts` owns the settings and routes. Its default and
`production` modes have no routes, bindings, or public preview URLs. The local
`development` mode keeps those same route-free settings.
`startup-canary` deploys the existing route-free `-canary` Worker;
`same-zone-canary` deploys the separate same-zone Worker without a route.
Only `same-zone-canary-route` and `production-routes` attach their respective
routes. Unknown modes and Worker Previews are rejected. `make worker-route-plan`
prints the production patterns from this same configuration after installing
the Worker dependencies.

The guarded Makefile targets select these modes and disable automatic resource
provisioning. The pinned `cf deploy` enables remote-conflict checking internally,
replacing the old `wrangler deploy --strict` flag. Validation regenerates binding
and runtime types under ignored `.cloudflare/types/`, type-checks the code and
configuration, dry-runs all five modes, and profiles startup. The generated
Workers declarations overlap Node's web globals, so TypeScript skips declaration
file checking while keeping application and configuration checking strict.
The local runtime regression test starts `cf dev`, which delegates to Vite,
and exercises the Worker in workerd. For local development, run
`npm --prefix workers/mastodon-well-known-proxy run dev`; the server listens on
`127.0.0.1:5173`. Set `MASTODON_DEV_PORT` to use a different port.

Run the isolated checks without contacting or changing Cloudflare:

```bash
make worker-test
make worker-validate
```

#### Stage 1 incidents and safe retry

The first Stage 1 deploy on August 24, 2026 attached the routes before the
Worker was tested on Cloudflare. The Worker then returned `502` for every
matched route. The fixed Mastodon endpoints were healthy: WebFinger,
host-meta, and nodeinfo each returned `200` when contacted directly.

The Worker module exported the numeric `MAX_RESPONSE_BYTES` constant. Workerd
interprets module exports as Worker entries and only accepts functions or an
exported handler, so the module failed during startup before it made an
upstream request. At that time, deleting the Worker restored the Django
endpoints. This has been reproduced with Wrangler 4.125.0 and local Miniflare.
The regression test starts the Worker through Vite's development server in
workerd, which catches invalid module exports that direct TypeScript unit tests
miss.

After the startup fix, the route-free workers.dev canary passed, but attaching
the Worker to the three `palewi.re` routes returned Worker-marked `502`
responses. `mastodon.palewi.re` is a proxied hostname in the same zone, so its
public fetch is a Worker-to-Worker subrequest. Cloudflare documents this as
[error 1042](https://developers.cloudflare.com/workers/observability/errors/)
and requires the
[`global_fetch_strictly_public`](https://developers.cloudflare.com/workers/configuration/compatibility-flags/#global-fetch-strictly-public)
compatibility flag. The flag is declared in `cloudflare.config.ts`.

The flag lets a public fetch enter the zone's routing. It must not allow the
upstream request to re-enter this Worker: Cloudflare's loop limit returns 1019
after 16 Worker invocations. The compiled production route plan is deliberately
limited to the exact `palewi.re` host, while the upstream is
`mastodon.palewi.re`; regression tests prove the three production patterns
cannot match that host. Do not add a `mastodon.palewi.re` route to this Worker.

The production Worker configuration intentionally has no production routes and
disables both workers.dev and preview URLs. The optional startup canary and the
same-zone canary use separate named `cf` modes and Worker names, with
workers.dev and preview URLs explicitly enabled for their route-free checks, so
neither can update a Worker serving production routes. The same-zone canary only accepts
`/.well-known/cloudflare-worker-canary` when its named mode provides the
`CANARY_PATH` binding. It fetches the same fixed upstream's NodeInfo endpoint.
The production Worker has no such binding and returns `404` for this path.

The Vite-powered local runtime check catches module/runtime regressions in
workerd, but it cannot reproduce Cloudflare zone routing or error 1042. Passing
the same-zone canary below is therefore required before any production route
is attached.

To deploy, authenticate with local `npm exec -- cf auth login` from the Worker
directory, or an API token limited to the Cloudflare account and `palewi.re` zone that own these
routes. Automation needs **Account > Workers Scripts > Edit**, **Zone > Workers
Routes > Edit**, and **Zone > Zone > Read** for only the `palewi.re` zone. Save
it as the `CLOUDFLARE_API_TOKEN` Copilot Agents secret and save the owning
account ID as the `CLOUDFLARE_ACCOUNT_ID` secret. This deploy token is separate
from the read-only `whoami` token above; never reuse a broader token. The
account must already own the proxied `palewi.re` zone.

```bash
# 1. Build and test locally. This does not contact Cloudflare.
make worker-test
make worker-validate

# 2. Optional: deploy and verify a route-free workers.dev startup canary.
# The startup-canary mode explicitly re-enables public preview access.
# It confirms startup only; it cannot approve same-zone traffic.
CONFIRM_WORKER_CANARY_DEPLOY=1 make worker-canary-deploy
BASE_URL="https://the-url-printed-by-cf" make worker-verify-canary
CONFIRM_WORKER_DELETE_CANARY=1 make worker-delete-canary

# 3. Deploy a separate same-zone canary with no route, then attach only its
# non-production path.
CONFIRM_WORKER_SAME_ZONE_CANARY_DEPLOY=1 make worker-same-zone-canary-deploy
CONFIRM_WORKER_ATTACH_SAME_ZONE_CANARY=1 make worker-attach-same-zone-canary

# 4. Confirm the public same-zone fetch returns the Worker marker and NodeInfo.
BASE_URL="https://palewi.re" make worker-verify-same-zone-canary

# 5. Delete the same-zone canary, which also detaches its only route. Do not
# attach production routes unless this verification and cleanup both succeeded.
CONFIRM_WORKER_DELETE_SAME_ZONE_CANARY=1 make worker-delete-same-zone-canary

# 6. Attach and verify only the three production discovery routes.
CONFIRM_WORKER_ATTACH_ROUTES=1 make worker-attach-routes
make worker-verify-production
```

`worker-verify-canary` and `worker-verify-production` check valid requests for
all three discovery endpoints:

- WebFinger with `resource=acct:palewire@palewi.re` returns
  `application/jrd+json; charset=utf-8`.
- Host-meta returns `application/xrd+xml; charset=utf-8`.
- Nodeinfo returns `application/json; charset=utf-8`.

Each must return `200` and the exact
`X-Palewire-Discovery-Proxy: cloudflare-worker-v1` marker. The verifier is a
POSIX `/bin/sh` script and accepts `BASE_URL` for controlled local tests or a
canary. It uses bounded curl retries and, after route attachment, waits 15
seconds between up to four marker checks to allow Cloudflare propagation. It
fails immediately for a bad status or content type, and exits non-zero when the
marker never appears.

`worker-verify-same-zone-canary` is also a POSIX `/bin/sh` script. It checks
the canary's `200`, Worker marker, NodeInfo content type, and NodeInfo `links`
response. If a canary fails, do not attach the production routes. If production
verification fails with a bad status or content type, follow the emergency
recovery procedure below:

```bash
CONFIRM_WORKER_DETACH_ROUTES=1 make worker-detach-routes
```

This uses `cf workers delete <name> --force`, which removes the Worker and its
routes and works with either `cf` OAuth or `CLOUDFLARE_API_TOKEN`. Run the same
operation explicitly for final cleanup when needed:

```bash
CONFIRM_WORKER_DELETE=1 make worker-delete
```

All deployment, attachment, and deletion commands are intentionally guarded.
They work with either `cf auth login` OAuth or `CLOUDFLARE_API_TOKEN`; no
token value appears in a command. Deleting either canary removes only that
separate Worker and its route. Deleting the production Worker removes its
attached routes. Django has no fallback for these routes.

### Legacy redirect Worker

`project/redirects.yaml` is the readable, validated source of truth for legacy
redirects. It currently has 21 exact paths and 8 dynamic patterns.
`project/redirect_manifest.py` is pure Python validation and route-plan tooling
used by the Worker tests, deployment commands, and production verifier.
`workers/legacy-redirects/` reads that same file through Vite's `?raw` import
and has no `fetch()` call. It uses the pinned `cf` CLI and named modes in
`cloudflare.config.ts`; Vite and the pinned `@cloudflare/vite-plugin` handle
builds and local development. From the repository root, run
`npm --prefix workers/legacy-redirects run dev` (`cf dev`) or
`npm --prefix workers/legacy-redirects run build` (`cf build`). The
`development` mode is route-free, keeps workers.dev and
preview URLs disabled, and does not attach production routes. The local server
listens on `127.0.0.1:5173` by default; set `LEGACY_DEV_PORT` to use another
port. `cf workers types` generates the optional canary binding type before
TypeScript validation. Generated `.cloudflare/` files stay untracked. A
matching request receives a 302, its manifest destination, and
`X-Palewire-Legacy-Redirect: cloudflare-worker-v1`. Queries are dropped.

The generated plan has 36 explicit `palewi.re` routes for the 29 manifest
entries. Every pattern has one terminal wildcard, which Cloudflare requires;
there are no infix wildcards and no `palewi.re/*` route. The root-level date
pattern uses ten digit-prefixed routes (`0*` through `9*`) because Cloudflare
cannot express four constrained path segments in one route. Those routes do
not match any current page, and the Worker returns 404 for a malformed suffix
instead of proxying to an origin. This Worker does not fetch a same-zone origin, so
`global_fetch_strictly_public` is neither needed nor enabled. Its tests assert
that redirect matches never create a subrequest.

The production smoke workflow runs the same verifier after deployment. It
checks every exact rule, two representative cases for each dynamic rule, the
exact `Location`, the Worker marker, and adjacent non-legacy paths. Canary and
production verification use a 20-second curl timeout and wait 15 seconds
between bounded retries for route propagation. Static-site verification also
retries temporary status mismatches while newly deployed assets propagate.

Authenticate from `workers/legacy-redirects` with `npm exec -- cf auth login`,
or use a dedicated Cloudflare token for deployment, restricted to the owning
account and `palewi.re` zone. It needs only **Account > Workers Scripts >
Edit**, **Zone > Workers Routes > Edit**, and **Zone > Zone > Read**. The
read-only `make cloudflare-check` token remains limited to **User > User
Details > Read** and **User > Memberships > Read**. Store either token only as
`CLOUDFLARE_API_TOKEN`; keep the required account ID as
`CLOUDFLARE_ACCOUNT_ID`; never commit either value.

```bash
# Stage 1: local manifest, runtime, and configuration checks.
make legacy-worker-test
make legacy-worker-validate
make legacy-worker-route-plan

# Optional route-free startup canary. It cannot validate zone routing.
CONFIRM_LEGACY_WORKER_CANARY_DEPLOY=1 make legacy-worker-canary-deploy
# Verify the workers.dev URL printed by cf with a representative redirect.
BASE_URL="https://the-url-printed-by-cf" scripts/verify-legacy-redirects.sh
CONFIRM_LEGACY_WORKER_DELETE_CANARY=1 make legacy-worker-delete-canary

# Required production-zone canary: deploy it without routes, then attach only
# /legacy-redirects-canary. It does not redirect and is disabled in production.
CONFIRM_LEGACY_WORKER_SAME_ZONE_CANARY_DEPLOY=1 make legacy-worker-same-zone-canary-deploy
CONFIRM_LEGACY_WORKER_ATTACH_SAME_ZONE_CANARY=1 make legacy-worker-attach-same-zone-canary
BASE_URL="https://palewi.re" make legacy-worker-verify-same-zone-canary
CONFIRM_LEGACY_WORKER_DELETE_SAME_ZONE_CANARY=1 make legacy-worker-delete-same-zone-canary

# Attach all generated production routes only after the canary is deleted.
CONFIRM_LEGACY_WORKER_ATTACH_ROUTES=1 make legacy-worker-attach-routes
# Bounded propagation-aware checks cover every exact path, two cases per
# dynamic pattern, Location, marker, and adjacent current paths.
WORKER_MARKER_ATTEMPTS=4 WORKER_MARKER_WAIT_SECONDS=15 make legacy-worker-verify-production
```

The `production-routes` mode asks the Python validator for the 36-route
production plan. The default production mode has no routes; only the explicit
attachment modes add routes. Dry runs cover all five modes and preserve the
YAML imported by Vite.

Every mutating command requires its named confirmation variable. The
post-merge deployment runs the same canary, cleanup, route attachment, and
verification sequence automatically. The verifier waits for the marker during
route propagation but fails immediately on a bad status or Location.

GitHub releases summarize meaningful batches of deployed changes. See
[RELEASING.md](RELEASING.md) for the changelog and release process.
