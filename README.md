# Ansible Playbooks

Playbooks for service provisioning using Ansible.

## Usage

1. Install Ansible and Galaxy dependencies:

    ```console
    $ make install-ansible
    $ make install-galaxy-deps
    ```

1. Enable the virtualenv:

    ```console
    $ eval $( make activate )
    $ ansible --version
    ```

1. Configure the Ansible Vault password:

    ```console
    $ doppler login

    $ make vault-password
    ```

1. Configure any required SSH keys and run Ansible against hosts:

    ```console
    $ export ANSIBLE_PRIVATE_KEY_FILE=~/.ssh/fcorp/oracle/production.pem

    $ ansible all -i inventories/oracle/production/example.ini -m ping

    $ ansible-playbook playbooks/oracle/role-example.yml -i inventories/oracle/production/example.ini
    ```

## Cleanup

To remove the Ansible virtualenv and downloaded collections/roles, run:

```console
$ make clean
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
