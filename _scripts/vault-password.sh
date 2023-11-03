#!/usr/bin/env bash
#
# vault-password.sh
#
# A simple wrapper for the 'keyring' Python CLI to store, get or delete the Ansible Vault
# password from the operating system's keyring.
#
# Dependencies:
#   - 'keyring' Python package
#
# Usage:
#   vault-password.sh
#   vault-password.sh delete
#   echo 'my-secret' | vault-password.sh
#
##

set -e
set -o pipefail

ScriptName="$( basename "$0" )"
readonly ScriptName

readonly KeyringService="fcorp-ansible-playbooks"
readonly KeyringUsername="vault-password"

: "${DEBUG:=""}"
: "${VAULT_PASSWORD_BACKEND:="keyring"}"


_msg()
{
    echo -e "[$ScriptName] $*" >&2
}

_debug()
{
    if [[ -n "$DEBUG" ]] ; then
        _msg "$*"
    fi
}

get_password_from_keyring()
{
    local password

    if read -t 0 ; then
        _debug "Saving password"

        password="$( < /dev/stdin )"
        echo "$password" | keyring set "$KeyringService" "$KeyringUsername"
        exit $?
    fi

    case "$1" in
        ""|get)
            _debug "Getting password"

            if ! keyring get "$KeyringService" "$KeyringUsername" ; then
                _msg "Error: Vault password was not found on keyring or could not be fetched from it"
                exit 1
            fi
        ;;
        del|delete)
            _debug "Deleting password"
            keyring del "$KeyringService" "$KeyringUsername"
        ;;
        *)
            echo "Error: unknown option: $1" >&2
            exit 2
        ;;
    esac
}

main()
{
    case "$VAULT_PASSWORD_BACKEND" in
        keyring)
            get_password_from_keyring "$@"
        ;;

        none)
            _msg "Note: skipping Vault password"
        ;;

        *)
            _msg "Error: unrecognized VAULT_PASSWORD_BACKEND: '$VAULT_PASSWORD_BACKEND'"
            exit 2
        ;;
    esac
}


main "$@"
