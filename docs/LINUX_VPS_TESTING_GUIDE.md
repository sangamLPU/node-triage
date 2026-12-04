# Safe Linux testing guide for a production host

This guide runs the current v0.3 diagnostics on a Linux server you operate without changing services, packages, firewall rules, SSH settings or application data. It is a smoke test of read-only behavior, not a way to simulate a failed production service.

The tool's Linux integration tests deliberately create a child process to verify timeout cleanup. Run those only in the disposable Docker/VM environment described in [Testing](TESTING.md), never on a production host.

Do not use the `--live-local` demo on a production host; that demo intentionally starts a temporary HTTP server. Use the CLI commands below instead.

## Before starting

- Confirm you are connected to the VPS you own and that your plan permits local diagnostic commands.
- Choose a quiet period and keep your normal SSH session open. Do not run the tool with `sudo` or as `root`.
- Use a trusted copy of the reviewed source checkout. Put it in a new directory under your home directory; do not copy it over an existing application directory.
- Do not run service stop/restart commands, `apt update`/`upgrade`, firewall or SSH changes, `dd`, recursive disk scans, or any `NODE_TRIAGE_INTEGRATION=1` command during this live check.
- If a step asks for a system package installation or elevated privilege, stop and ask before changing the server.

## 1. Check the environment

In your SSH terminal, run:

```bash
id -un
python3 --version
cat /etc/os-release
```

Record the distribution and Python version when you run these checks. Keep account details and the resulting reports private.

If Python is older than 3.11, the virtual-environment module is unavailable, or the OS is outside the target, stop. Do not install packages or replace system Python as part of this review.

## 2. Prepare an isolated environment

Transfer or check out the reviewed source into a new path such as `$HOME/node-triage-review`. Then, from that project directory:

```bash
umask 077
python3 -m venv "$HOME/.venvs/node-triage-review"
. "$HOME/.venvs/node-triage-review/bin/activate"
python -m pip install .
node-triage version
node-triage --help
```

This installs Python dependencies into the dedicated virtual environment and may download them from the configured Python package index. It does not install operating-system packages or a background service. If the venv creation or dependency installation fails, stop and record the error; do not retry with `sudo` or system-site-package options.

If either example directory already exists, choose a new review-specific name rather than reusing or replacing it.

## 3. Run the read-only checks

Start with one full diagnostic snapshot, then inspect individual areas only if you need to understand a result:

```bash
node-triage diagnose --profile hosting
node-triage system
node-triage storage
node-triage network
node-triage services
node-triage security
node-triage web
```

These commands inspect local counters and configuration and query selected systemd state. They do not require root. Configuration validators do **not** run by default. A skipped or unknown check is an availability limitation; do not use elevated privileges just to make it pass. `security` uses effective SSH defaults and limited UFW status; it is not a security certification.

To inspect one application port on this VPS without contacting an external system, add an explicitly selected local listener check:

```bash
node-triage network --listen-port 3000
```

If you have a specific service failure and want available journal metadata, optionally run a bounded incident report for that unit:

```bash
node-triage incident --service nginx --since 2h --format markdown \
  --output "$HOME/node-triage-incident.md"
```

Use a service unit that actually exists on the VPS. Journal access may be denied to a normal account; that should remain an incomplete result. Raw log messages are discarded. Do not run configuration validators or `--full` as part of the first live smoke test.

The v0.3 focused workflows can be checked with known service/port values. Use a unit and port that actually match your application. These scenarios are read-only; the optional `--probe-http` sends a single HTTP `HEAD /` to `127.0.0.1` and does not read a response body or test public access:

```bash
node-triage troubleshoot --scenario storage --profile hosting
node-triage troubleshoot --scenario service-crash --service nginx --since 30m --profile hosting
node-triage troubleshoot --scenario website-unavailable --service nginx --port 80 --probe-http --profile hosting
```

If you do not know the service unit or expected port, do not guess; omit the focused check and record that the value is unknown. Custom service names may be redacted in an exported report. Journal access may remain incomplete for an ordinary account.

For this first production-host smoke test, do not use `--full`: it runs an APT simulation without package-manager locking, so a concurrent package operation could change state while it runs, and the count is not security-specific. Do not supply a network destination unless you have a specific host and port you intend to test. The optional DNS/TCP checks contact only the one destination you enter, but are unnecessary for verifying local command behavior.

## 4. Save and review private reports

Choose filenames that do not already exist. The report command refuses to overwrite files and requests owner-only file permissions on POSIX systems:

```bash
node-triage report --format markdown --profile hosting \
  --output "$HOME/node-triage-review.md"
node-triage report --format json --profile hosting \
  --output "$HOME/node-triage-review.json"
stat -c '%a %n' "$HOME/node-triage-review.md" "$HOME/node-triage-review.json"
less "$HOME/node-triage-review.md"
```

Check that each report says **independent and unofficial**, lists the checks that actually ran, and contains no hostnames, IP addresses, usernames, filesystem paths, raw logs, credentials or unexpected private details. General reports use schema 2.0; focused scenario reports use schema 1.0. The tool uses metric allowlists and common-pattern text redaction, including known token patterns and PEM private-key blocks, but this is not a universal secret scanner. Review the complete files before sharing them with anyone. Do not attach raw command output or config/log files.

If `stat` does not show mode `600`, keep the report private and do not share it until you understand the file permissions on that filesystem.

## 5. What this live test does not prove

This smoke test does not simulate disk exhaustion, inode exhaustion, a failed daemon, a firewall block, a resolver outage or a read-only root filesystem. Do not create those conditions on a production VPS. Those scenarios belong in unit fixtures and the disposable Linux integration image. It also does not prove performance, uptime, overall security, or whether an issue lies within the hosting provider's infrastructure.

## 6. Record the result safely

For your review notes, record the OS release, Python version, command exit codes, skipped/unknown checks and any finding IDs. Avoid sending the full report until you have reviewed and redacted it yourself.

The tool does not install an agent or create system services/configuration. The venv and report files remain in the home-directory paths you chose. Keep or remove those specific review artifacts only after confirming their paths; no system cleanup is needed.
