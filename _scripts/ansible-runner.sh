#!/usr/bin/env bash
#
# ansible-runner.sh
#
# Bootstrap and/or configure a KVM instance using a service and (optional) role
# preconfigured in the specified playbooks repository.
#
##

set -o pipefail

readonly ProgramName="ansible-runner"
readonly ProgramVersion="0.2.0"

readonly AnsibleRepoUrl="http://git.prd.lab.flaudisio.cloud/ansible-playbooks.git"
readonly AnsibleRepoDir="/opt/ansible-playbooks"
readonly AnsibleVenvDir="/opt/ansible-control"

readonly ConfigDir="/etc/ansible-runner"
readonly ConfigFile="${ConfigDir}/ansible-runner.conf"
readonly LogFile="/var/log/ansible-runner.log"

# Initialize environment variables
: "${REPO_VERSION:="main"}"
: "${DISABLE_OUTPUT_REDIRECT:=""}"
: "${VAULT_PASSWORD:=""}"
: "${ANSIBLE_VAULT_PASSWORD_FILE:="${ConfigDir}/vault-password"}"
: "${EXTRA_PLAYBOOKS:=""}"

export ANSIBLE_VAULT_PASSWORD_FILE
export DEBIAN_FRONTEND="noninteractive"


_msg()
{
    echo -e "$*" >&2
}

_run()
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

_run_with_retry()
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

_check_files_exist()
{
    local file
    local error=0

    for file in "$@" ; do
        if [[ ! -f "$file" ]] ; then
            _msg "Error: file '$file' not found"
            error=1
        fi
    done

    return $error
}

_get_node_name()
{
    hostname -s
}

setup_logging()
{
    [[ -n "$DISABLE_OUTPUT_REDIRECT" ]] && return 0

    # Send the script output to stdout and the log file
    # Ref: https://unix.stackexchange.com/a/145654
    exec > >( tee -a -i "$LogFile" ) 2>&1
    _msg "Notice: redirecting script output to $LogFile"
}

check_required_vars()
{
    local -r var_names=(
        PROVIDER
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

create_config_dir()
{
    _msg "--> Creating config dir"

    _run install -v -d -m 755 -o root -g root "$ConfigDir"
}

save_config()
{
    _msg "--> Saving config file"

    cat <<EOF > "$ConfigFile"
REPO_VERSION='${REPO_VERSION}'
PROVIDER='${PROVIDER}'
ENVIRONMENT='${ENVIRONMENT}'
SERVICE='${SERVICE}'
NODE_NAME='${NODE_NAME}'
EXTRA_PLAYBOOKS='${EXTRA_PLAYBOOKS}'
EOF
}

load_config()
{
    _msg "--> Loading config file"

    # shellcheck disable=SC1090
    if ! source "$ConfigFile" ; then
        _msg "Error: could not read config file '$ConfigFile'; aborting"
        exit 1
    fi
}

create_vault_password_file()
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

install_system_deps()
{
    _msg "--> Installing system dependencies"

    _run apt-get update --quiet
    _run apt-get install --quiet --yes --no-install-recommends \
        python3 \
        python3-venv \
        git \
        make
}

update_ansible_repo()
{
    local -r remote_branch="origin/$REPO_VERSION"
    local -r status_file="/var/tmp/${ProgramName}.checksum"
    local saved_commit
    local head_commit

    if [[ ! -d "$AnsibleRepoDir" ]] ; then
        _msg "--> Cloning Playbooks repository (version: $REPO_VERSION)"

        _run git clone --quiet "$AnsibleRepoUrl" "$AnsibleRepoDir"
        _run git -C "$AnsibleRepoDir" checkout "$REPO_VERSION"

        return 0
    fi

    _msg "--> Fetching Playbooks repository"

    # Make sure repository still works if URL is changed
    _run git -C "$AnsibleRepoDir" remote set-url origin "$AnsibleRepoUrl"

    _run git -C "$AnsibleRepoDir" fetch --all --prune --quiet

    _msg "--> Checking current commit"

    saved_commit="$( cat "$status_file" 2> /dev/null )"
    head_commit="$( git -C "$AnsibleRepoDir" rev-parse "$remote_branch" 2> /dev/null )"

    if [[ "$saved_commit" == "$head_commit" ]] ; then
        _msg "--> The saved commit is the current commit on HEAD ($REPO_VERSION); no need to update the repository"
        return 0
    fi

    _msg "--> Updating repository (version: $REPO_VERSION)"

    _run git -C "$AnsibleRepoDir" checkout --force "$REPO_VERSION"
    _run git -C "$AnsibleRepoDir" reset --hard "$remote_branch"

    _msg "--> Repository updated!"

    _msg "--> Saving current repo commit"

    echo "$head_commit" > "$status_file"
}

install_or_update_ansible()
{
    _msg "--> Installing/updating Ansible and playbook dependencies"

    _run_with_retry make -C "$AnsibleRepoDir" install-all VENV_DIR="$AnsibleVenvDir"
}

run_ansible()
{
    # NOTE: the venv dir must be added to the *end* of PATH so the Python binaries
    # in the control and managed virtualenvs are NOT symlinked to the venv binary
    _run export PATH="${PATH}:${AnsibleVenvDir}/bin"

    # Example: inventories/homelab/production/nomad-01.ini
    local -r inventory_file="inventories/${PROVIDER}/${ENVIRONMENT}/${SERVICE}.ini"
    local -r playbook_file="playbooks/${PROVIDER}/role-${SERVICE}.yml"

    local ansible_node_name="${NODE_NAME}"

    if [[ -z "$ansible_node_name" ]] ; then
        _msg "--> Getting node name (to use in Ansible --limit option)"

        if ! ansible_node_name="$( _get_node_name )" ; then
            _msg "--> Could not get node name; aborting to avoid wrong Ansible execution"
            exit 1
        fi
    fi

    _msg "--> Using node name '$ansible_node_name'"

    _msg "--> Setting Ansible command options"

    local -r ansible_opts=( --connection "local" --inventory "$inventory_file" --limit "$ansible_node_name" --diff )

    _run pushd "$AnsibleRepoDir"

    _msg "--> Checking if inventory and playbook files exist"

    _check_files_exist "$inventory_file" "$playbook_file" || exit 1

    # Output Ansible version to help on troubleshooting
    _run ansible --version

    _msg "--> Running node default playbook"

    _run_with_retry ansible-playbook "$playbook_file" "${ansible_opts[@]}"

    local extra_playbooks=()
    local extra_playbook

    IFS=',' read -r -a extra_playbooks <<< "$EXTRA_PLAYBOOKS"

    _msg "--> Number of extra playbooks: ${#extra_playbooks[@]}"

    for extra_playbook in "${extra_playbooks[@]}" ; do
        _msg "--> Running playbook '$extra_playbook'"

        _run_with_retry ansible-playbook "playbooks/${extra_playbook}" "${ansible_opts[@]}"
    done

    _run popd

    _msg "--> Ansible playbooks successfully run!"
}

main()
{
    local sleep_secs

    _msg "Starting ${ProgramName} v${ProgramVersion} at $( date )"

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
            sleep_secs="$( shuf -i 1-20 -n 1 )"

            _msg "--> Running in cron mode - sleeping for $sleep_secs seconds"
            sleep "$sleep_secs"

            load_config
            check_required_vars

            update_ansible_repo
            install_or_update_ansible
            run_ansible
        ;;

        *)
            _msg "Usage: $ProgramName [--init|--packer-build|--user-data|--cron]"
            exit 2
        ;;
    esac

    _msg "Program finished at $( date )"
}

# Start logging as soon as possible
setup_logging

main "$@"
