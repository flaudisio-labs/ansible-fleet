---
name: semaphore-operations
description: Use when the user asks to deploy, update, configure, ping, reboot, backup, check status, manage, or run commands on any host or group in the homelab or OCI infrastructure. Also use when specific hosts are mentioned (hp-01, dell-01, nomad-*, monitoring-*) or infrastructure categories (bare metal, VMs, monitoring, Nomad, OCI). Use instead of exploring repository files for operational tasks.
---

# Semaphore Operations

## Overview

All infrastructure operations go through **Semaphore** via MCP tools. Discover templates and
inventories dynamically — never hardcode IDs.

Constants: `project_id=1` (Labs), `environment_id=2` (`Labs - default`)

## Core Rule: Semaphore-First

Operational task → Semaphore MCP first, always. Do NOT grep/glob/read the repository for
anything operational — not for host configs, playbook paths, existing deployments, or template
details. The template name and playbook path from `semaphore_list_templates` tell you what it does.

Only explore `playbooks/`, `inventories/`, `roles/` when **editing** config or looking up
versions. If the user asks "what version of X" or "edit variable Y" — that's config work, use
the repo. If they ask to deploy, check status, ping, reboot, backup, or run anything — Semaphore only.

## Red Flags

These thoughts mean STOP — you are about to violate Semaphore-First:

| Thought | Reality |
|---------|---------|
| "Let me read the playbook first to understand it" | The template name and `last_task` tell you enough. Run it. |
| "Let me grep the repo for the template" | `semaphore_list_templates` returns every template immediately. |
| "Let me check the inventory file to see if hp-01 is there" | `semaphore_list_inventory` + `semaphore_run_task` handles this. |
| "I need repo context before running" | No. Run first, enrich later if needed. |

**All of these mean: Stop. Use Semaphore MCP tools first.**

## Discovery Workflow

1. **Discover**: `semaphore_list_templates(1)` + `semaphore_list_inventory(1)`

2. **Match** user intent to a template by name/playbook — look for host name (e.g., "hp-01"
   → "Deploy - hp-01") or operation keyword ("update", "ping", "reboot", "backup", "run command").

3. **Resolve inventory**:
   - If the template's default inventory uses path `inventories/localhost/` and the target is a
     remote host → override with the correct inventory
   - Host-level templates like `Deploy - X` already have the right inventory

4. **Run**: `semaphore_run_task(project_id=1, template_id=..., inventory_id=..., limit="<host>", follow=True)`

5. **Monitor** with a delay between polls — do not hammer the API:

   ```bash
   semaphore_get_task(1, <task_id>)
   sleep 15  # wait before next poll
   semaphore_get_task(1, <task_id>)
   ```

   Fetch raw output only on completion or failure — it is too large for routine polling.

   On success: `semaphore_get_task_raw_output(1, <task_id>)`
   On failure: `semaphore_analyze_task_failure(1, <task_id>)`

## Inventory Resolution

Maintenance templates (`Maint - Ping`, `Maint - Run command`, `Maint - Reboot system`,
`Maint - Backup system`, and `Maint - Update hosts` #2) default to the `localhost` inventory.
Override when targeting remote hosts — except `Maint - Update hosts` #25 and #26, which are
copies already bound to the homelab and OCI inventories.

Derive the correct inventory by inspecting each inventory's path field:

| Inventory path | Hosts |
|----------------|-------|
| `inventories/homelab/` (bare-metal.ini) | asus-01, dell-01, hp-01 |
| `inventories/homelab/vms.ftlabs.yml` | nomad-*, monitoring-* |
| `inventories/oci/` (servers.ini) | fleet-*, wireguard-01 |

Check `task_params.allow_override_inventory` on the template to confirm override is permitted.

## Survey Variables

Templates with `survey_vars` need values passed via the `environment` param:

| Template | Survey vars |
|----------|-------------|
| Maint - Reboot system (#11) | `{"confirm_run": "yes", "run_serial": "1", "reboot_timeout": "600"}` |
| Maint - Backup system (#9) | `{"run_serial": "5", "run_prune": "1"}` |
| Maint - Run command (#10) | `{"cmd": "uname -a"}` |
| Maint - Ping (#1) | `{"run_serial": "5", "pause_secs": "0"}` |
| Maint - Update hosts (#2, #25, #26) | `{"run_serial": "2"}` |
| Maint - Fix Nomad server peers (#12) | `{"confirm_run": "no"}` — required; only `yes` runs |
| Semaphore - Cleanup cache (#14) | `project_id`, `repository_id`, `template_id`, `rm_args` |
| dell-01 - filesyncer (#15, #16) | `{"cmd": "~/scripts/filesyncer.sh <mode> --delete"}` |

## Deployment Order (from scratch)

```text
base → netplan/filesystem → docker → consul → nomad → ft-alloy
```

## Common Rollout Sequences

These are canned sequences for full-stack deployments. Run each template one at a
time, in order; stop on the first failure.

When the user asks to "deploy all homelab instances" or "deploy all homelab tasks",
match the "Deploy -" templates below (not bare-metal hostnames — hp-01, dell-01,
etc. are individual host playbooks within this set).

| Sequence | Order | Template name | Template ID |
|----------|-------|---------------|-------------|
| Homelab | 1 | Deploy - dell-01 | 3 |
|          | 2 | Deploy - nomad-servers | 5 |
|          | 3 | Deploy - nomad-clients | 6 |
|          | 4 | Deploy - hp-01 | 17 |
|          | 5 | Deploy - monitoring-servers | 4 |
|          | 6 | Deploy - monitoring-agents | 13 |
|          | 7 | Deploy - asus-01 | 24 |
| OCI      | 1 | Deploy - fleet | 7 |
|          | 2 | Deploy - wireguard | 8 |

`Deploy - asus-01` is an independent LXD host — step 7 has no ordering constraint against
steps 1–6. The LXC playbooks (`lxc-servers.yml`, `lxc-instances.yml`) have no Semaphore
templates yet, so they cannot be rolled out through Semaphore.

The fields `environment_id=2`, `playbook`, and `inventory_id` are already baked
into each template — no overrides needed. If a template ID has changed, fall
back to matching by name via `semaphore_list_templates`.
