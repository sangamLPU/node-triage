#!/usr/bin/env bash
# Manual-only laboratory harness. Do not run on a VPS, production/shared host, or persistent WSL.
set -Eeuo pipefail

readonly REQUIRED_CONFIRMATION='I CONFIRM THIS IS A DISPOSABLE LINUX VM'
readonly RUN_ID="$(/usr/bin/python3 -c 'import secrets; print(secrets.token_hex(6))')"
readonly UNIT="node-triage-demo-${RUN_ID}.service"
readonly PORT="$(/usr/bin/python3 - <<'PY'
import secrets
import socket

for _ in range(100):
    candidate = secrets.randbelow(40_000) + 20_000
    with socket.socket() as sock:
        try:
            sock.bind(("127.0.0.1", candidate))
        except OSError:
            continue
    print(candidate)
    break
else:
    raise SystemExit("Could not reserve an unused high loopback port")
PY
)"
readonly UNIT_FILE="/run/systemd/system/${UNIT}"
readonly REPORT_DIR="${HOME}/node-triage-demo-${RUN_ID}"
readonly JSON_REPORT="${REPORT_DIR}/incident.json"
readonly MARKDOWN_REPORT="${REPORT_DIR}/incident.md"
unit_file_created=0

cleanup() {
    local exit_status=$?
    trap - EXIT INT TERM
    if (( unit_file_created )); then
        sudo systemctl stop "$UNIT" >/dev/null 2>&1 || true
        sudo rm -f -- "$UNIT_FILE" || true
        sudo systemctl daemon-reload >/dev/null 2>&1 || true
        printf '\nCleanup attempted for generated unit %s.\n' "$UNIT" >&2
    fi
    exit "$exit_status"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

fail() {
    printf 'Refusing to continue: %s\n' "$1" >&2
    exit 1
}

[[ "${EUID}" -ne 0 ]] || fail "run as an ordinary user, not root."
[[ "${NODE_TRIAGE_ALLOW_SYSTEMD_DEMO:-}" == YES ]] || fail \
    "first set NODE_TRIAGE_ALLOW_SYSTEMD_DEMO=YES in this disposable VM."
[[ -r /proc/1/comm ]] || fail "cannot verify the init process."
[[ "$(cat /proc/1/comm)" == systemd ]] || fail "systemd is not PID 1."
command -v sudo >/dev/null || fail "sudo is required for the isolated temporary unit."
command -v systemctl >/dev/null || fail "systemctl is unavailable."
command -v journalctl >/dev/null || fail "journalctl is unavailable."
command -v ss >/dev/null || fail "ss is unavailable (install iproute2 in the disposable VM)."
command -v grep >/dev/null || fail "grep is unavailable."
command -v tail >/dev/null || fail "tail is unavailable."
command -v node-triage >/dev/null || fail "install this project in an isolated venv first."
[[ -x /usr/bin/python3 ]] || fail "/usr/bin/python3 is unavailable."
[[ -d /run/systemd/system ]] || fail "the systemd runtime unit directory is unavailable."
[[ ! -e "$UNIT_FILE" ]] || fail "generated unit path unexpectedly already exists."
[[ ! -e "$REPORT_DIR" ]] || fail "generated private report directory unexpectedly exists."

printf 'This procedure changes systemd state in this VM by adding one temporary unit.\n'
printf 'Use a dedicated disposable VM for this demonstration.\n'
read -r -p "Type exactly: ${REQUIRED_CONFIRMATION}: " confirmation
[[ "$confirmation" == "$REQUIRED_CONFIRMATION" ]] || fail "confirmation did not match."

systemctl is-system-running --quiet || fail "systemd is not running normally."
if ss -H -ltn "sport = :${PORT}" | grep -q .; then
    fail "the selected loopback port is already in use. Re-run to choose another port."
fi
sudo -v
umask 077
mkdir -m 700 -- "$REPORT_DIR"

unit_file_created=1
sudo tee "$UNIT_FILE" >/dev/null <<UNIT
[Unit]
Description=Node Triage disposable failing loopback web demo ${RUN_ID}

[Service]
Type=simple
User=nobody
ExecStart=/usr/bin/python3 -m http.server ${PORT} --bind 127.0.0.1 --node-triage-invalid-option
Restart=no
TimeoutStartSec=10s
UNIT
sudo systemctl daemon-reload

printf '\nStarting disposable unit; its invalid application argument should cause a real startup failure.\n'
sudo systemctl start "$UNIT" || true
for _attempt in {1..20}; do
    [[ "$(sudo systemctl show "$UNIT" --property=ActiveState --value)" == failed ]] && break
    sleep 0.25
done
[[ "$(sudo systemctl show "$UNIT" --property=ActiveState --value)" == failed ]] || \
    fail "systemd did not report the generated unit as failed; no incident report will be accepted."

printf '\nIndependent systemd ground truth:\n'
systemd_ground_truth="$(sudo systemctl show "$UNIT" \
    --property=Id --property=ActiveState --property=SubState --property=Result \
    --property=ExecMainStatus --no-pager)"
printf '%s\n' "$systemd_ground_truth"
grep -qx 'ActiveState=failed' <<<"$systemd_ground_truth" || \
    fail "systemd ground truth did not show ActiveState=failed."
grep -qx 'Result=exit-code' <<<"$systemd_ground_truth" || \
    fail "systemd ground truth did not show Result=exit-code."
grep -qx 'ExecMainStatus=2' <<<"$systemd_ground_truth" || \
    fail "the expected Python argument-parse exit status 2 was not observed."
printf '\nBounded service journal (last 10 lines):\n'
journal_output="$(sudo journalctl --unit="$UNIT" --since=-5min --no-pager --lines=20 --output=short-iso)"
printf '%s\n' "$journal_output" | tail -n 10
grep -Fq -- 'unrecognized arguments: --node-triage-invalid-option' <<<"$journal_output" || \
    fail "journal evidence did not confirm the harness's expected invalid-argument failure."
printf '\nLoopback listener state for port %s (expected empty):\n' "$PORT"
ss -H -ltn "sport = :${PORT}" || true

printf '\nCollecting reports as the ordinary user; raw logs are not written into them.\n'
node-triage troubleshoot --scenario website-unavailable --service "$UNIT" \
    --port "$PORT" --since 5m --description \
    'Controlled disposable-VM demonstration: local web service failed to start.' \
    --format json --output "$JSON_REPORT"
node-triage troubleshoot --scenario website-unavailable --service "$UNIT" \
    --port "$PORT" --since 5m --description \
    'Controlled disposable-VM demonstration: local web service failed to start.' \
    --format markdown --output "$MARKDOWN_REPORT"

/usr/bin/python3 - "$UNIT" "$PORT" "$JSON_REPORT" "$MARKDOWN_REPORT" <<'PY'
import json
import pathlib
import stat
import sys

unit, port_text, json_path_text, markdown_path_text = sys.argv[1:]
json_path = pathlib.Path(json_path_text)
markdown_path = pathlib.Path(markdown_path_text)
document_text = json_path.read_text(encoding="utf-8")
markdown_text = markdown_path.read_text(encoding="utf-8")
if unit in document_text or unit in markdown_text:
    raise SystemExit("Privacy check failed: generated unit name appears in an export")
document = json.loads(document_text)
if document.get("service_label") != "[REDACTED SERVICE]":
    raise SystemExit("Expected the generated service identifier to be redacted")
checks = {item.get("check_id"): item for item in document.get("checks", [])}
service_state = checks.get("troubleshoot.service", {}).get("metrics", {}).get("service_state")
if service_state != "failed":
    raise SystemExit(f"Expected failed systemd evidence; got {service_state!r}")
listener_key = f"port_{port_text}_listeners"
listeners = checks.get("network.listeners", {}).get("metrics", {}).get(listener_key)
if listeners != 0:
    raise SystemExit(f"Expected no listener on the selected port; got {listeners!r}")
if "Evidence of a specific failure" not in markdown_text:
    raise SystemExit("Markdown does not summarize the observed service failure")
for path in (json_path, markdown_path):
    mode = stat.S_IMODE(path.stat().st_mode)
    if mode != 0o600:
        raise SystemExit(f"Expected private mode 0600 for {path.name}; got {mode:o}")
print("Validation passed: service failed, selected port has no listener, service name redacted, both reports mode 0600.")
PY

printf '\nReports are private local artifacts under %s. Review them and delete this directory when finished.\n' "$REPORT_DIR"
printf 'The result confirms a startup failure only; investigate the ground-truth journal before attributing a cause.\n'

