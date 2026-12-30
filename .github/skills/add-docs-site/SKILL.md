---
name: add-docs-site
description: Put a project's documentation live at palewi.re/docs/<name>/ by adding its route through a pull request. Use when a new documentation site needs a web address, when palewi.re/docs/<name>/ returns 404, or when asked to add or remove a docs route.
---

# Add a documentation site

Documentation is uploaded to the `palewire-docs` S3 bucket, one folder per
project. The `reverse-proxy` Worker serves each folder at
`palewi.re/docs/<name>/`. Adding a site means adding its name to a list in this
repository. Never add or edit the route in the Cloudflare dashboard: the next
deploy may remove it.

This skill may be followed from another project. Do the work in a fresh
checkout or worktree of `palewire/palewi.re`, on a branch from `origin/main`,
and follow that repository's `AGENTS.md`.

## Before you start

- `<name>` is the folder in the bucket, normally the project's repository name.
- The documentation must already be published. This should return `200`:

  ```bash
  curl -s -o /dev/null -w '%{http_code}\n' http://palewire-docs.s3-website-us-east-1.amazonaws.com/<name>/
  ```

  If it does not, finish publishing first. A route without a page fails the
  site check after deploy. The one exception is a site with only nested pages:
  check one of those pages instead.

## Steps

1. Add `<name>` to `workers/reverse-proxy/sites.json`, in alphabetical order.
2. Only if the site has no home page, add one of its pages to `CHECK_PAGES` in
   `scripts/verify_docs_sites.py`.
3. If the site should be listed on `/code/` or `/guides/`, ask the owner, then
   add it to `coltrane/content/docs.yaml`.
4. Run `make check` and `make reverse-proxy-worker-test`.
5. Open a pull request. `AGENTS.md` says which label it needs. Say that merging
   deploys the Worker.
6. Get the owner's approval before merging.
7. After merging, watch the `CI` run on `main`. It deploys the Worker and then
   requests every site. Then open `https://palewi.re/docs/<name>/`.

To remove a site, delete its name in the same way, then check in the Cloudflare
dashboard that its route is gone.
