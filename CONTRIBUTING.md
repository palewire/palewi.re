# Contributing

Read [AGENTS.md](AGENTS.md) first. It is the guide for people and coding agents.

Prepare a clone or worktree. This installs locked dependencies and pre-commit hooks.

```sh
make bootstrap
```

Run the same lint, type, Django, content and test checks that CI runs.

```sh
make check
```

Before opening a pull request, apply exactly one changelog label: `feature`,
`improvement`, `fix`, `maintenance` or `skip-changelog`. See
[RELEASING.md](RELEASING.md) for how releases work.

Lint and type-check suppressions (`# noqa`, `# ty: ignore`) are tracked in
`scripts/suppression_baseline.json`. `make check` fails if a new one appears.
Write the reason after the rule. If a reviewer agrees a new suppression is
needed, run
`uv run python scripts/check_suppression_inventory.py --write-baseline --allow-growth`.
