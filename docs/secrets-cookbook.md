# Ansible Secrets Cookbook

How to work with the encrypted variables in `inventories/`. No prior SOPS knowledge needed.

## How it fits together

- **SOPS** encrypts the *values* of a YAML file and leaves the keys readable. You can grep for
  `secret_grafana_admin_password`, but not read its value without the key.
- **age** is the key type. One keypair protects every file. The private key lives at
  `~/.config/sops/age/ansible-playbooks.keys.txt` (set through `SOPS_AGE_KEY_FILE` in `mise.toml`,
  so another repository's key file cannot overwrite it) and is fetched from Doppler by
  `mise run sops:key`. In production the same key reaches Semaphore tasks as `SOPS_AGE_KEY`. SOPS
  still reads every identity source it finds, so this only prevents write collisions between
  repositories; it does not hide keys stored elsewhere.
- **`.sops.yaml`** (repo root) says which public key to use for files matching `*.sops.yml`.
- **`secrets.sops.yml`** files live in `group_vars/` and `host_vars/` and hold `secret_*` variables.
  The plain `main.yml` next to them references those variables, e.g.
  `grafana_admin_password: "{{ secret_grafana_ini_security_admin_password }}"`.
- **`ansible.cfg`** enables the `community.sops.sops` vars plugin, so Ansible decrypts the files
  transparently at run time. Playbooks never see ciphertext.

## One-time setup

```bash
mise install                 # installs sops and age
mise run install             # Ansible, community.sops collection, roles
doppler login
mise run sops:key            # writes the repo's age key from Doppler
```

Verify:

```bash
sops --version                     # sops 3.13.3
age-keygen -y "$SOPS_AGE_KEY_FILE" # your public key
```

The public key must match the `age:` entry in `.sops.yaml`.

## Reading secrets

### Show a whole file

```bash
sops decrypt inventories/oci/group_vars/all/secrets.sops.yml
```

Output goes to your terminal. Do not redirect it into a file inside the repository.

### Show a single value

```bash
sops decrypt --extract '["secret_caddy_cloudflare_api_token"]' \
  inventories/homelab/host_vars/dell-01/secrets.sops.yml
```

### Find which file holds a variable

Variable names are not encrypted, so plain grep is enough:

```bash
grep -rn 'secret_ubuntu_pro_token' inventories --include='secrets.sops.yml'
```

### Check that a file is encrypted

```bash
sops filestatus inventories/oci/group_vars/all/secrets.sops.yml
# {"encrypted":true}

grep -q '^sops:' inventories/oci/group_vars/all/secrets.sops.yml && echo encrypted
```

List every encrypted file:

```bash
grep -rl '^sops:' inventories --include='*.sops.yml'
```

### See who can decrypt a file

Recipients are public metadata, not encrypted:

```bash
grep 'recipient:' inventories/oci/group_vars/all/secrets.sops.yml
```

### Compare with an older revision

`git diff` shows ciphertext only. Decrypt the old revision through a pipe:

```bash
git show HEAD~1:inventories/oci/group_vars/all/secrets.sops.yml |
  sops decrypt --input-type yaml --output-type yaml /dev/stdin
```

## Changing secrets

### Edit an existing file

```bash
sops edit inventories/oci/group_vars/all/secrets.sops.yml
```

SOPS opens the decrypted file in `$EDITOR` (override with `SOPS_EDITOR=nano`), then re-encrypts only
what you changed, so the git diff stays small. The decrypted copy exists only as an ephemeral temp
file while the editor is open.

### Create a new encrypted file

Use this when a new group or host needs its own secrets. The filename must end in `.sops.yml`:

```bash
sops inventories/homelab/host_vars/newhost/secrets.sops.yml
```

The editor opens empty; add at least one key before saving, otherwise SOPS has nothing to encrypt:

```yaml
secret_newhost_api_token: "change-me"
```

### Add a variable

Edit the relevant file, add `secret_<something>: <value>`, then reference it from the sibling
`main.yml`:

```yaml
# main.yml
newhost_api_token: "{{ secret_newhost_api_token }}"
```

Keep the `secret_` prefix. It is the convention that makes secrets greppable and reviewable.

### Set a value without an editor

Useful in scripts and for agents. The value must be JSON-encoded (strings in quotes, booleans and
numbers bare), and `--value-stdin` keeps it out of the process list:

```bash
printf '%s' '"new-secret-value"' | sops set \
  inventories/oci/group_vars/all/secrets.sops.yml '["secret_new_token"]' --value-stdin
```

### After any edit

```bash
mise run lint        # yamllint, markdownlint, shellcheck, and the "is it encrypted" guard
git add inventories && git commit -m "chore(inventories): update <what>"
git push
```

Semaphore pulls `main`, so the change is live on the next deployed task.

## Keys

### Generate a new keypair

```bash
mkdir -p ~/.config/sops/age && chmod 700 ~/.config/sops/age
age-keygen -o "$SOPS_AGE_KEY_FILE"   # refuses to overwrite
age-keygen -y "$SOPS_AGE_KEY_FILE"   # public key
```

Store the private key in Doppler without exposing it in your shell history or process list:

```bash
grep '^AGE-SECRET-KEY' "$SOPS_AGE_KEY_FILE" |
  doppler secrets set SOPS_AGE_KEY --project ansible-playbooks --no-interactive
```

Refresh the local copy from Doppler at any time with `mise run sops:key`.

Back the private key up offline. Doppler is a convenience, not a backup: if the project is lost and
the key is gone, every encrypted file is unrecoverable.

### Add another recipient (second machine, another person)

1. Get their age public key (`age-keygen -y <their keys.txt>`).
1. Add it to `.sops.yaml`:

```yaml
creation_rules:
  - path_regex: \.sops\.yml$
    age:
      - age1existing...
      - age1newrecipient...
```

1. Re-wrap the data key in every file for the new recipient set:

```bash
for f in $(grep -rl '^sops:' inventories --include='*.sops.yml'); do
  sops updatekeys --yes "$f"
done
```

You need a private key that can already decrypt the files. Commit `.sops.yaml` and the files.

### Remove a recipient

1. Delete the key from `.sops.yaml`.
1. Run the same `updatekeys --yes` loop.
1. Rotate the data key so the removed recipient cannot read ciphertext they already copied:

```bash
for f in $(grep -rl '^sops:' inventories --include='*.sops.yml'); do
  sops rotate --in-place "$f"
done
```

`updatekeys` only changes who can unwrap the existing data key; `rotate` generates a new data key
and re-encrypts every value. Removing a recipient without rotating leaves old copies readable.

### Replace the age key

Use this when the private key leaks, or for a planned key change. Order matters: the old key is
needed to re-wrap the files before the new one takes over.

1. Generate the new keypair to a temporary path. Do not overwrite the current key yet:

```bash
age-keygen -o /tmp/age-new-keys.txt
age-keygen -y /tmp/age-new-keys.txt   # new public key
```

1. Replace the `age:` value in `.sops.yaml` with the new public key.
1. Re-wrap every file while the old private key is still installed. `updatekeys` decrypts with the
   old key and re-wraps the data key for the recipients in `.sops.yaml`:

```bash
for f in $(grep -rl '^sops:' inventories --include='*.sops.yml'); do
  sops updatekeys --yes "$f"
done
```

1. Install the new key and update Doppler:

```bash
mv /tmp/age-new-keys.txt "$SOPS_AGE_KEY_FILE"
grep '^AGE-SECRET-KEY' "$SOPS_AGE_KEY_FILE" |
  doppler secrets set SOPS_AGE_KEY --project ansible-playbooks --no-interactive
```

1. Rotate every file so the old key cannot read the ciphertext it already copied:

```bash
for f in $(grep -rl '^sops:' inventories --include='*.sops.yml'); do
  sops rotate --in-place "$f"
done
```

1. Update the Semaphore Key Store entry `SOPS_AGE_KEY` with the new private key and deploy.
1. Verify with `sops decrypt` on one file, then commit and push.
1. Delete every copy of the old key: Doppler, other machines, backups.

Note: git history still contains ciphertext encrypted with the old key. Rotating protects future
commits, not the past; treating the repository as public requires the separate history cleanup.

## Semaphore and CI

- **Production**: the runner decrypts with the `SOPS_AGE_KEY` Key Store secret. The runner image
  needs the `sops` binary; the age key is the only secret that reaches the task.
- **GitHub Actions**: lint runs without any key, with the plugin disabled
  (`SOPS_ANSIBLE_AWX_DISABLE_VARS_PLUGIN_TEMPORARILY=1` in `mise run lint:ansible`). Never add the
  age key to GitHub secrets just to lint.
- After changing secrets, push to `main` and run the deploy template. No extra step is needed.

## Troubleshooting

| Symptom | Fix |
|---|---|
| `no identity matched any of the recipients` | Key missing/wrong: run `mise run sops:key`, check `age-keygen -y` |
| `sops: command not found` | Run `mise install` and retry |
| `Could not unmarshal input data` | Add `--input-type yaml --output-type yaml` |
| `SOPS vars plugin: file ... is not encrypted` | The file is plaintext; encrypt it |
| `secret vars must be SOPS-encrypted` on commit | Same cause, caught by prek; encrypt the file |
| `Value for --set is not valid JSON` | JSON-encode it: `'"value"'`, `true`, `42` |
| `ansible-inventory` shows a `sops` variable | Expected metadata; ignore it |
| Huge diff after a change | `rotate` re-encrypts all; `edit` only changes |

## Rules of thumb

- Never write plaintext to disk. Decrypt to the terminal or a pipe.
- Never put secret values in commit messages, issues, chat, or CI logs.
- Never commit the age key. It lives at `$SOPS_AGE_KEY_FILE`, outside the repository.
- One file per group or host; `secret_*` names only.
- Role defaults (`roles/local/*/defaults/main.yml`) are **not** encrypted yet. Do not add secrets
  there.
