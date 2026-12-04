> DEMONSTRATION ONLY — synthetic fixture with fictional customer and server data.

# Node Triage incident handoff

> Independent and unofficial. Diagnostic evidence is not a root-cause or provider-responsibility decision.
> Review and redact this report before sharing it.

## 1. Incident summary

- Incident type: Storage or write problem
- Customer-reported symptom: \[DEMO FIXTURE\] Application reported a storage write issue.
- Affected service: postgresql
- Snapshot time (UTC): 2026-10-11T12:00:00+00:00
- Environment: Ubuntu 24.04 \(synthetic fixture\); kernel 6.8.0\-demo
- Overall assessment: **Possible issue requiring investigation**
- Ticket reference: `DEMO-001`

## 2. Most important observations

- **OBS-001 — Root filesystem capacity:** Root filesystem utilization: 97.0%; inode utilization: 99.2%; read\-only: false. Why it matters: Point\-in\-time capacity does not establish the app's write path or cause. *(`filesystem`; `storage.root`)*
- **OBS-002 — Additional filesystem inventory:** One local mounted filesystem was inspected; its path is withheld. Why it matters: Bounded counters only; mount paths and files were not inspected. *(`filesystem`; `storage.mounts`)*
- **OBS-003 — Selected service state:** The selected service was active at snapshot time. Why it matters: Current state only; historical health and app routes remain unverified. *(`snapshot`; `troubleshoot.service`)*

## 3. Likely investigation areas

### Confirmed observations

- **Confirmed** (EVT-001): One timestamped selected\-service error record was available; its timing does not establish a connection to storage conditions.

### Plausible explanations

No evidence-supported causal explanation was identified.

### Unknown or unverified

See the evidence gaps below.

## 4. Recommended next steps

1. Compare space and inode usage with the filesystem used by the failing application.
2. Ask an administrator to review relevant application errors; do not delete files based only on this report.

## 5. Evidence gaps

- No customer files or file contents were searched.
- Capacity indicators do not establish why a write failed.
- This is synthetic fixture evidence, not a live VPS diagnosis.

## 6. Technical appendix

### Report metadata

- Product version: 0.3.0
- Report schema: 1.0
- Scenario key: `storage`
- Profile: hosting
- Loopback HTTP probe requested: false

### Complete observation register

- **OBS-001** (`storage.root`, warning): Root filesystem utilization: 97.0%; inode utilization: 99.2%; read\-only: false.
- **OBS-002** (`storage.mounts`, warning): One local mounted filesystem was inspected; its path is withheld.
- **OBS-003** (`troubleshoot.service`, warning): The selected service was active at snapshot time.

### Checks and structured metrics

#### `storage.root` — WARNING

Collected root filesystem capacity and inode utilization.

- `inode_usage_percent`: `99.2`
- `mounted_filesystem_count`: `2`
- `readonly`: `False`
- `total_gb`: `75.0`
- `usage_percent`: `97.0`
- `used_gb`: `72.75`

#### `storage.mounts` — WARNING

Collected bounded capacity indicators for local mounted filesystems.

- `inspected_mount_count`: `1`
- `mount_0_filesystem_type`: `ext4`
- `mount_0_inode_usage_percent`: `99.2`
- `mount_0_readonly`: `False`
- `mount_0_state`: `ok`
- `mount_0_usage_percent`: `97.0`
- `mount_count`: `1`

#### `troubleshoot.service` — WARNING

Queried one optional selected storage\-related service.

- `service_restart_count`: `0`
- `service_state`: `active`
- `service_unit_found`: `True`

### Timestamped event timeline

- **EVT-001** 2026-10-11T11:58:00+00:00 — service_error: A journal record for the selected service had error\-level priority.

### Complete conclusion register

- **Confirmed** (OBS-001): The root filesystem snapshot reported space utilization of 97.0% and inode utilization of 99.2%; this does not prove the cause of any individual write failure.
- **Confirmed** (EVT-001): One timestamped selected\-service error record was available; its timing does not establish a connection to storage conditions.

### All recorded limitations

- No customer files or file contents were searched.
- Capacity indicators do not establish why a write failed.
- This is synthetic fixture evidence, not a live VPS diagnosis.

### Investigation areas (not diagnoses)

- Synthetic evidence illustrates the structure of a human support handoff; it is not a root\-cause determination.

### Complete recommended-action list

- Compare space and inode usage with the filesystem used by the failing application.
- Ask an administrator to review relevant application errors; do not delete files based only on this report.

### Privacy and interpretation

Exports use allowlisted, sanitized summaries and structured metrics; raw command output, journal lines, configuration contents, local paths, credentials and application response bodies are not exported. Sanitization is pattern-based and is not a universal secret scanner. Review the full report before sharing. A successful collection check does not establish application health; a loopback result does not establish public reachability; event timing does not prove causation.

### Hosting support context

This report reflects evidence from the guest system. Check your hosting agreement for support coverage, then review the report before sharing it with your provider.
