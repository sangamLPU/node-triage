# Testing and quality checks

## Unit and quality checks

From an installed development environment:

```bash
python -m pip install '.[dev]'
python -m pytest -m "not integration"
python -m ruff check .
python -m ruff format --check .
python -m mypy src/node_triage
python -m pip check
uv lock --check
```

The unit suite uses deterministic inputs and mocks for systemd, journald, resource counters, route/resolver data, service failures, timeouts and sensitive text. It covers failure cases without causing real host failures.

## Opt-in Linux integration tests

Run these only inside a disposable Linux container or VM. They validate installed CLI output, process-group cleanup on timeout, a loopback HTTP response and the complete live-local website demo.

```bash
NODE_TRIAGE_INTEGRATION=1 python -m pytest -m integration -q
```

The tests use an unprivileged temporary HTTP service bound to `127.0.0.1`; one test returns HTTP 503 to a `HEAD` request. The test shuts the service down after inspection. They do not access an external host or inject failures into systemd, the filesystem or the network. Never set the integration flag on a production host.

The Dockerfile defaults to Ubuntu 24.04 and runs as a regular user. For a manual disposable image:

```bash
docker build -f tests/integration/Dockerfile -t node-triage-integration .
docker run --rm node-triage-integration
```

Choose Debian with `--build-arg BASE_IMAGE=debian:12` or `debian:13`. GitHub Actions builds separate Ubuntu 24.04, Debian 12 and Debian 13 integration images. A configured workflow is not a passing result; inspect the run after you publish.
