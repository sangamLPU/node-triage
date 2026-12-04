# Contributing

Thanks for considering a contribution to Node Triage, an independent Linux diagnostics project.

## Development setup

```bash
python -m venv .venv
. .venv/bin/activate
python -m pip install '.[dev]'
python -m pytest
python -m ruff check .
python -m ruff format --check .
python -m mypy src/node_triage
```

## Contribution expectations

- Keep diagnostics read-only, offline by default, bounded, and least-privilege.
- Route every subprocess through the audited allowlist; never use `shell=True`.
- Return structured results rather than printing from diagnostic modules.
- Update the privacy allowlist for any new report field and add a test proving identifying data is excluded.
- Add deterministic rule tests for healthy and failing cases and explain evidence limitations.
- Keep diagnostics provider-neutral and avoid collecting account credentials.
- Do not claim compatibility, test success, performance improvement or support savings without evidence.

