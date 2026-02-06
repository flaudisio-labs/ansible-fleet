#!/usr/bin/env bash
#
# ansible-runner.sh
#
# Bootstrap and/or configure a KVM instance using a service and (optional) role
# preconfigured in the specified playbooks repository.
#
##

set -o pipefail

# Script configuration
readonly SCRIPT_NAME="ansible-runner"
readonly SCRIPT_VERSION="0.4.0"

readonly REPO_URL="http://git.home.flaudisio.cloud/ansible-playbooks.git"
readonly REPO_DIR="/opt/ansible-playbooks"
readonly VENV_DIR="/opt/ansible"

readonly CONFIG_DIR="/etc/ansible-runner"
readonly CONFIG_FILE="${CONFIG_DIR}/ansible-runner.conf"
readonly FORCE_UPDATE_FILE="${CONFIG_DIR}/force-ansible-update"
readonly SKIP_RUN_FILE="${CONFIG_DIR}/skip-run"

# Script environment variables
: "${REPO_VERSION:="main"}"
: "${DISABLE_OUTPUT_REDIRECT:=""}"
: "${VAULT_PASSWORD:=""}"
: "${RUN_LIST:="%service%"}"

# Ansible environment variables
: "${ANSIBLE_VAULT_PASSWORD_FILE:="${CONFIG_DIR}/vault-password"}"

# Setup
export ANSIBLE_VAULT_PASSWORD_FILE
export DEBIAN_FRONTEND="noninteractive"


function _msg()
{
    echo -e "$*" >&2
}

function _run()
{
    _msg "+ $*"

    local exit_on_error=1

    if [[ "$1" == "--no-exit" ]] ; then
        exit_on_error=0
        shift
    fi

    "$@" && return 0

    if [[ $exit_on_error -eq 1 ]] ; then
        _msg "Error running command; exiting"
        exit 1
    fi

    _msg "Warning: error running command"
    return 1
}

function _run_with_retry()
{
    local -r max_retries=2
    local run_count=0

    # Retry up to $max_retries times to be more resilient in case of intermittent errors (e.g. network timeouts)
    while true ; do
        if _run --no-exit "$@" ; then
            # Command ran successfully, exit function
            return 0
        fi

        (( run_count++ ))

        if [[ $run_count -gt $max_retries ]] ; then
            _msg "Unrecoverable error running command; exiting"
            exit 1
        fi

        _msg "Retrying... (${run_count}/${max_retries})"
        sleep 2
    done
}

function check_required_vars()
{
    local -r var_names=(
        INVENTORY
        ENVIRONMENT
        SERVICE
    )
    local var_name
    local error=0

    _msg "--> Checking required environment variables"

    for var_name in "${var_names[@]}" ; do
        if [[ -z "${!var_name}" ]] ; then
            _msg "Error: you must set the ${var_name} variable"
            error=1
        fi
    done

    [[ $error -ne 0 ]] && exit 2

    # Use service name for the role when it's not defined
    [[ -z "$ROLE" ]] && ROLE="$SERVICE"

    return 0
}

function create_config_dir()
{
    _msg "--> Creating config dir"

    _run install -v -d -m 755 -o root -g root "$CONFIG_DIR"
}

function save_config()
{
    _msg "--> Saving config file"

    cat <<EOF > "$CONFIG_FILE"
REPO_VERSION='${REPO_VERSION}'
INVENTORY='${INVENTORY}'
ENVIRONMENT='${ENVIRONMENT}'
SERVICE='${SERVICE}'
NODE_NAME='${NODE_NAME}'
RUN_LIST='${RUN_LIST}'
EOF
}

function load_config()
{
    _msg "--> Loading config file"

    # shellcheck disable=SC1090
    if ! source "$CONFIG_FILE" ; then
        _msg "Error: could not read config file '$CONFIG_FILE'; aborting"
        exit 1
    fi
}

function create_vault_password_file()
{
    _msg "--> Configuring Vault password"

    if [[ -z "$VAULT_PASSWORD" ]] ; then
        _msg "Error: you must set the VAULT_PASSWORD variable"
        exit 2
    fi

    vault_password_dir="$( dirname "$ANSIBLE_VAULT_PASSWORD_FILE" )"

    if [[ ! -d "$vault_password_dir" ]] ; then
        _run install -v -d -m 700 -o root -g root "$vault_password_dir"
    fi

    echo "$VAULT_PASSWORD" > "$ANSIBLE_VAULT_PASSWORD_FILE"

    _run chown -v root:root "$ANSIBLE_VAULT_PASSWORD_FILE"
    _run chmod -v 600 "$ANSIBLE_VAULT_PASSWORD_FILE"
}

function install_system_deps()
{
    _msg "--> Installing system dependencies"

    if grep -q -E -i 'ubuntu|debian' /etc/os-release ; then
        _run apt-get update --quiet
        _run apt-get install --quiet --yes --no-install-recommends \
            python3 \
            python3-venv \
            git \
            jq \
            make
    elif grep -q -E -i 'amazon|rocky' /etc/os-release ; then
        _run dnf install --assumeyes \
            git \
            jq \
            make
    else
        _msg "Error: unsupported distribution; aborting"
        exit 1
    fi
}

function update_ansible_repo()
{
    local -r remote_branch="origin/$REPO_VERSION"
    local -r status_file="/var/tmp/${SCRIPT_NAME}.checksum"
    local saved_commit
    local head_commit

    if [[ ! -d "$REPO_DIR" ]] ; then
        _msg "--> Cloning Playbooks repository (version: $REPO_VERSION)"

        _run git clone --quiet "$REPO_URL" "$REPO_DIR"
        _run git -C "$REPO_DIR" checkout "$REPO_VERSION"

        return 0
    fi

    _msg "--> Fetching Playbooks repository"

    # Make sure repository still works if URL is changed
    _run git -C "$REPO_DIR" remote set-url origin "$REPO_URL"
    _run git -C "$REPO_DIR" fetch --all --prune --quiet

    _msg "--> Checking current commit"

    saved_commit="$( cat "$status_file" 2> /dev/null )"
    head_commit="$( git -C "$REPO_DIR" rev-parse "$remote_branch" 2> /dev/null )"

    if [[ "$saved_commit" == "$head_commit" ]] ; then
        _msg "--> The saved commit is the current commit on HEAD ($REPO_VERSION); no need to update the repository"
        return 0
    fi

    _msg "--> Updating repository (version: $REPO_VERSION)"

    _run git -C "$REPO_DIR" checkout --force "$REPO_VERSION"
    _run git -C "$REPO_DIR" reset --hard "$remote_branch"

    _msg "--> Repository updated!"

    _msg "--> Saving current repo commit"

    echo "$head_commit" > "$status_file"
}

function install_or_update_ansible()
{
    if [[ -d "$VENV_DIR" && ! -f "$FORCE_UPDATE_FILE" ]] ; then
        _msg "--> An Ansible virtualenv has been found and file '$FORCE_UPDATE_FILE' does not exist, skipping Ansible update"
        return 0
    fi

    _msg "--> Installing/updating Ansible and playbook dependencies"

    _run_with_retry make -C "$REPO_DIR" install VENV_DIR="$VENV_DIR"

    if [[ -f "$FORCE_UPDATE_FILE" ]] ; then
        _msg "--> Ansible successfully installed/updated, removing force update file"

        _run rm -v -- "$FORCE_UPDATE_FILE"
    fi
}

function _get_node_name()
{
    if [[ -z "$NODE_NAME" ]] ; then
        hostname -s
        return $?
    fi

    echo "$NODE_NAME"
}

function run_ansible()
{
    # NOTE: the virtualenv directory must be added to the *end* of PATH so Python binaries
    # in the control and managed virtualenvs are NOT symlinked to the venv binary
    _run export PATH="${PATH}:${VENV_DIR}/bin"

    # Example: inventories/homelab/production/example.ini
    local -r inventory_file="inventories/${INVENTORY}/${ENVIRONMENT}/${SERVICE}.ini"
    local -r playbook_dir="playbooks"
    local ansible_limit

    _msg "--> Entering Ansible repo directory"

    _run pushd "$REPO_DIR"

    if [[ ! -f "$inventory_file" ]] ; then
        _msg "--> Error: inventory file '$inventory_file' does not exist; aborting"
        exit 1
    fi

    if ! ansible_limit="$( _get_node_name )" ; then
        _msg "--> Could not get node name; aborting to avoid wrong Ansible execution"
        exit 1
    fi

    local -r ansible_opts=( --connection "local" --inventory "$inventory_file" --limit "$ansible_limit" --diff )

    _msg "--> Setting up node run list"

    local playbooks=()
    local playbook_file

    IFS=',' read -r -a playbooks <<< "$RUN_LIST"

    _msg "--> Node playbooks: ${playbooks[*]}"

    for playbook_file in "${playbooks[@]}" ; do
        if [[ "$playbook_file" == "%service%" ]] ; then
            playbook_file="${INVENTORY}/${SERVICE}.yml"
        fi

        _msg "--> Running playbook '$playbook_file'"

        _run_with_retry ansible-playbook "${playbook_dir}/${playbook_file}" "${ansible_opts[@]}"
    done

    _run popd

    _msg "--> Ansible playbooks successfully run!"
}

function main()
{
    _msg "Starting ${SCRIPT_NAME} v${SCRIPT_VERSION} at $( date )"

    case "$1" in
        --init)
            _msg "--> Running in config initialization mode"

            check_required_vars
            create_config_dir
            create_vault_password_file
            save_config
        ;;

        --packer-build)
            _msg "--> Running in 'packer build' mode"

            ENVIRONMENT="production"
            INVENTORY="homelab"
            SERVICE="packer-build"
            NODE_NAME="localhost"

            check_required_vars
            create_config_dir
            create_vault_password_file
            install_system_deps

            update_ansible_repo
            install_or_update_ansible
            run_ansible
        ;;

        --user-data)
            _msg "--> Running in user data mode"

            check_required_vars
            create_config_dir
            save_config
            install_system_deps

            update_ansible_repo
            install_or_update_ansible
            run_ansible
        ;;

        --cron)
            if [[ -f "$SKIP_RUN_FILE" ]] ; then
                _msg "--> File '$SKIP_RUN_FILE' exists; skipping run"
                exit 0
            fi

            _msg "--> Running in cron mode"

            load_config
            check_required_vars

            update_ansible_repo
            install_or_update_ansible
            run_ansible
        ;;

        *)
            _msg "Usage: $SCRIPT_NAME [--init|--packer-build|--user-data|--cron]"
            exit 2
        ;;
    esac

    _msg "Program finished at $( date )"
}

main "$@"
