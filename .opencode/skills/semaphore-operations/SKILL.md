---
name: semaphore-operations
description: Use when the user asks to deploy, update, configure, ping, reboot, backup, check status, manage, or run commands on any host or group in the homelab or OCI infrastructure. Also use when specific hosts are mentioned (hp-01, dell-01, nomad-*, monitoring-*) or infrastructure categories (bare metal, VMs, monitoring, Nomad, OCI). Use instead of exploring repository files for operational tasks.
---

# Semaphore Operations

## Overview

All infrastructure operations go through **Semaphore** via MCP tools. Discover templates,
inventories and survey variables dynamically: never hardcode IDs, host lists or variable
defaults — the API is the source of truth and the only thing that cannot go stale.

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
| "I remember the template ID" | IDs change. Resolve by name from `semaphore_list_templates`. |
| "I need repo context before running" | No. Run first, enrich later if needed. |

**All of these mean: Stop. Use Semaphore MCP tools first.**

## Discovery Workflow

1. **Discover**: `semaphore_list_templates(1)` + `semaphore_list_inventory(1)`. The template
   list carries each playbook path and `survey_vars`; the inventory list carries names and paths.

2. **Match** user intent to a template by name/playbook — look for host name (e.g., "hp-01"
   → "Deploy - hp-01") or operation keyword ("update", "ping", "reboot", "backup", "run command").

3. **Resolve inventory** — never from memory. `semaphore_list_inventory` returns each
   inventory's name and path but no host list, so take the host→inventory link from the
   templates: a host's or group's own `Deploy -` template carries the inventory that covers it
   (e.g. `Deploy - nomad-servers` → the "homelab - virtual machines" inventory). Then:
   - `Maint -` templates (ping, run command, reboot, backup) default to the `localhost`
     inventory — override with the host's own inventory when targeting a remote host.
   - The `Maint - Update hosts` copies already bound to the homelab and OCI inventories need
     no override.
   - Host-level templates like `Deploy - X` already have the right inventory.
   - Check `task_params.allow_override_inventory` on the template to confirm override is permitted.

4. **Survey variables**: templates with `survey_vars` need values passed via the `environment`
   param. Read the names, types, defaults and `required` flags from the template entry — a
   `required` var has no usable fallback. Confirmation-style vars (reboot, `Maint - Fix Nomad
   server peers`) only proceed on `yes`.

5. **Run**: `semaphore_run_task(project_id=1, template_id=..., inventory_id=..., limit="<host>", follow=True)`

6. **Monitor** with a delay between polls — do not hammer the API:

   ```bash
   semaphore_get_task(1, <task_id>)
   sleep 15  # wait before next poll
   semaphore_get_task(1, <task_id>)
   ```

   Fetch raw output only on completion or failure — it is too large for routine polling.

   On success: `semaphore_get_task_raw_output(1, <task_id>)`
   On failure: `semaphore_analyze_task_failure(1, <task_id>)`

## Deployment Order (from scratch)

```text
base → netplan/filesystem → docker → consul → nomad → ft-alloy
```

## Common Rollout Sequences

Canned sequences for full-stack deployments. Run each template one at a
time, in order; stop on the first failure. Resolve every template by name via
`semaphore_list_templates` — never reuse an ID from memory.

When the user asks to "deploy all homelab instances" or "deploy all homelab tasks",
match the "Deploy -" templates below (not bare-metal hostnames — hp-01, dell-01,
etc. are individual host playbooks within this set).

| Sequence | Order | Template name |
|----------|-------|---------------|
| Homelab  | 1 | Deploy - dell-01 |
|          | 2 | Deploy - nomad-servers |
|          | 3 | Deploy - nomad-clients |
|          | 4 | Deploy - hp-01 |
|          | 5 | Deploy - monitoring-servers |
|          | 6 | Deploy - monitoring-agents |
|          | 7 | Deploy - asus-01 |
| OCI      | 1 | Deploy - fleet |
|          | 2 | Deploy - wireguard |

`Deploy - asus-01` is an independent LXD host — step 7 has no ordering constraint against
steps 1–6. The LXC playbooks (`lxc-servers.yml`, `lxc-instances.yml`) have no Semaphore
templates yet, so they cannot be rolled out through Semaphore.

`environment_id`, `playbook` and `inventory_id` are already baked into each template — no
overrides needed.
