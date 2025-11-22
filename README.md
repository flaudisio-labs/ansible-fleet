# Ansible Playbooks

Playbooks for provisioning servers using Ansible.

## Usage

1. Install required tools using [mise-en-place](https://mise.jdx.dev/getting-started.html):

    ```bash
    mise install
    ```

1. Install Ansible and Galaxy dependencies:

    ```bash
    mise run install
    ```

1. Enable the virtualenv:

    ```bash
    eval $( mise run venv-activate )
    mise run show-env
    ```

1. Configure the Ansible Vault password:

    ```bash
    doppler login

    mise run vault-password
    ```

1. Configure any required SSH keys and run Ansible against hosts:

    ```bash
    export ANSIBLE_PRIVATE_KEY_FILE=~/.ssh/fcorp/oci/production.pem

    ansible all -i inventories/oci/production/example.ini -m ping

    ansible-playbook -i inventories/oci/production/example.ini playbooks/oci/example.yml
    ```

## Cleanup

To remove the Ansible virtualenv and downloaded collections/roles, run:

```bash
mise run clean
```

## Bootstrapping new servers

New servers need only the `python3` executable. For continuous configuration, the [ansible-runner script](_scripts/ansible-runner.sh)
should be configured on nodes by using one or more of the following methods:

1. [Packer](_docs/ansible-runner-examples/packer-build.sh) - see the [Golden Images](https://github.com/fcorp-team/golden-images)
   repository
1. [User data](_docs/ansible-runner-examples/user-data.sh) - see the [Terraform Catalog](https://github.com/fcorp-team/terraform-service-catalog)
   repository
1. [Ansible role](roles/local/ansible-runner)

## License

© 2023 FCorp
