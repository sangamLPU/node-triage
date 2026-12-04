# Node Triage demonstration artifacts

The checked-in scenario reports remain deterministic synthetic fixtures in
[`examples/demos/`](../../examples/demos/). They are useful for reviewing format and wording,
but they are not measurements from a customer VPS or proof of a live incident.

## Capture a fresh real-host baseline

To capture a baseline on a Linux server you operate, run the interactive troubleshooting
command as an ordinary user. For web-specific evidence, choose
the website/application scenario, then choose “I'm not sure” for the service. Enter
`Baseline snapshot; no confirmed website outage reported` as the symptom. This selects web
context for local checks; it does not assert that an outage exists. With no selected service or
port, the optional loopback HTTP probe is not run. Save to a new private path and review it
locally before sharing:

```bash
umask 077
node-triage troubleshoot --profile hosting --output "$HOME/node-triage-real-vps-baseline.md"
```

The interactive flow can collect safe general evidence without a named service. Do not add
`sudo`, a public-network probe, or a guessed service name. If you are not assessing web-related
symptoms, use `node-triage diagnose`. Reports stay on the host where they are generated.

## Optional controlled systemd failure harness

[`run_controlled_systemd_failure.sh`](run_controlled_systemd_failure.sh) is a reproducible
laboratory procedure, not an executed demonstration. It creates one uniquely named temporary
systemd unit under `/run`, runs an invalid argument against Python's built-in HTTP server bound
only to loopback, collects ground truth and two private Node Triage reports, and removes only
that generated unit during cleanup.

Run it only in a dedicated disposable Linux VM that you can reset. The script requires a
working systemd as PID 1, a non-root account, installed project/OS utilities, explicit
environment opt-in, and a typed confirmation. It invokes `sudo` only for the generated unit,
systemd reload/state inspection and bounded journal query. Use a dedicated disposable VM.
The harness has received a syntax check only. Review the script and its output before sharing
any report. Before generating reports, it checks
systemd's failed state, exit result/status, the exact invalid-argument journal message, and then
validates the expected service state, absent listener, redacted unit name and private file modes.

On a dedicated disposable Ubuntu/Debian VM, after reviewing the script and opening a shell in
the repository, the intended manual sequence is:

```bash
python3 --version
systemctl is-system-running
python3 -m venv .venv
. .venv/bin/activate
python -m pip install .
NODE_TRIAGE_ALLOW_SYSTEMD_DEMO=YES bash docs/demo/run_controlled_systemd_failure.sh
```

The script stops unless you type the full disposable-VM confirmation. Its only report output
is written to a new mode-`0700` directory under your home directory. No report is copied into
the repository by the harness.

The [live loopback HTTP 503 example](../DEMOS.md) exercises the local probe without creating a systemd unit.
