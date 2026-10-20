# Secrets on Semaphore

How the Ansible runner decrypts `vault.sops.yml` files, and how to give it its own age key.

## Why a dedicated key

The runner container receives its private key as the `SOPS_AGE_KEY` environment variable, which is
visible to anything running as root in that container. That is a lower-trust place than your laptop,
so it gets its own keypair:

- your personal key stays on your machine and in Doppler;
- Semaphore's key lives only in the Semaphore database, never in this repository;
- either key can decrypt every file, because both are recipients in `.sops.yaml`;
- if the runner key leaks, you remove it and rotate, and your personal key is untouched.

## 1. Create the keypair

Use a private temporary directory, not a predictable path:

```bash
d="$( mktemp -d /tmp/sops-semaphore.XXXXXX )"
chmod 700 "$d"
age-keygen -o "$d/keys.txt"
chmod 600 "$d/keys.txt"
age-keygen -y "$d/keys.txt"        # Semaphore's public key
```

`age-keygen` refuses to overwrite an existing file. If it fails with "file exists", you are about to
reuse an old key by accident; pick a fresh path instead.

## 2. Add it as a recipient

`.sops.yaml` accepts a list. Append the new public key and keep yours:

```yaml
creation_rules:
  - path_regex: \.sops\.yml$
    age:
      - age1<your-personal-key>
      - age1<semaphore-public-key>
```

## 3. Re-wrap every file

This re-encrypts only the wrapped data key, not the values, and needs a key that can already
decrypt:

```bash
for f in $( grep -rl '^sops:' inventories --include='*.sops.yml' ) ; do
  sops updatekeys --yes "$f"
done
```

Each file now lists two recipients:

```bash
grep -c 'recipient:' inventories/oci/group_vars/all/vault.sops.yml   # 2
```

## 4. Prove the new key works on its own

sops loads every identity source it finds: `SOPS_AGE_KEY`, `SOPS_AGE_KEY_FILE` and
`~/.config/sops/age/keys.txt`. A successful decrypt therefore proves nothing on its own, because
your personal key may be the one doing the work. Hide it for the duration of the test:

```bash
personal="$HOME/.config/sops/age/keys.txt"
mv "$personal" "$personal.off"
SOPS_AGE_KEY="$( grep '^AGE-SECRET-KEY' "$d/keys.txt" )" \
  sops decrypt inventories/oci/group_vars/all/vault.sops.yml >/dev/null && echo ok
mv "$personal.off" "$personal"
```

If sops reports "no identity matched any of the recipients", the new public key is missing from
`.sops.yaml` or `updatekeys` was not run. Restore the key file first, then debug.

Then confirm your own key still works:

```bash
env -u SOPS_AGE_KEY sops decrypt inventories/oci/group_vars/all/vault.sops.yml >/dev/null && echo ok
```

## 5. Configure Semaphore

In project `Labs` → environment `Labs - default`, add a secret variable:

- **Name**: `SOPS_AGE_KEY` (exact; sops reads this variable itself)
- **Value**: the single `AGE-SECRET-KEY-1...` line from `$d/keys.txt`
- **Type**: secret, configured the same way as the old `VAULT_PASSWORD`

Do not use Semaphore's "Vaults" feature, and do not make it a plain variable.

Keep `VAULT_PASSWORD` and `VAULT_DISABLE_KEYRING` until a deploy has succeeded with the new key.
Then remove both and run one more task to confirm nothing depended on them.

Finally, destroy the local copy:

```bash
shred -u "$d/keys.txt" && rmdir "$d"
```

## 6. Commit

All encrypted files change in their `sops` metadata block; the secret values do not.

```bash
git add .sops.yaml inventories
git commit -m "chore(sops): add a dedicated semaphore recipient"
git push
```

## 7. Verify in production

After the branch is merged and the runner image contains `sops`:

1. `Maint - Ping` on one host. Expect success and no `[vault-keyring]` line.
2. `Deploy - <host>`. Expect success.
3. If a template fails with missing collections, run the `Semaphore - Cleanup cache` template and
   retry; each template reinstalls from `requirements.yml` on its next run.

## Rotating or removing the Semaphore key

Do this if the key leaks or the runner is rebuilt from scratch.

1. Remove its public key from `.sops.yaml`.
1. `sops updatekeys --yes` on every file (it can no longer unwrap the data key).
1. `sops rotate --in-place` on every file, so ciphertext copied earlier becomes useless:

```bash
for f in $( grep -rl '^sops:' inventories --include='*.sops.yml' ) ; do
  sops updatekeys --yes "$f"
  sops rotate --in-place "$f"
done
```

1. Generate a replacement keypair, add it as a recipient, and update the Semaphore secret.
1. Commit and deploy.

`updatekeys` alone is not enough when removing a key: it changes who can unwrap the existing data
key, but anyone who copied the file before still has that data key. `rotate` generates a new one.

## Notes

- **No backup needed.** If the Semaphore key is lost, generate a new one and repeat steps 1-6. Your
  personal key can always re-wrap the files.
- **Do not store it in Doppler.** Doppler holds your personal key; keeping the runner key out of it
  preserves the separation.
- **History.** Rotating protects future commits. Old commits remain decryptable with the old key, so
  making the repository public still requires the separate history cleanup.
- **One variable, one key.** `SOPS_AGE_KEY` accepts a single identity; do not concatenate keys.
