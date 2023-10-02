#!/bin/sh
#
# Dummy script to avoid the following warning on Semaphore and Ansible 2.14+:
#
# [WARNING]: Error in vault password file loading (default): Invalid vault
# password was provided from script (/path/to/script)
#
##

cat <<EOF
To use this script, set the ANSIBLE_VAULT_PASSWORD_FILE variable in your Semaphore
environments. Example:

{
  "ANSIBLE_VAULT_PASSWORD_FILE": "_scripts/vault-password-semaphore.sh"
}
EOF
