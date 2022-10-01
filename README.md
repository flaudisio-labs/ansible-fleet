# Ansible Playbooks

Playbooks for service provisioning using Ansible.

## Installation

```console
$ make install-ansible
$ make galaxy-deps
```

## Usage

1. Enable the virtualenv:

    ```console
    $ eval $( make activate )
    $ ansible --version
    ```

1. Create the Vault password file:

    ```console
    $ make vault-password-file
    ```

1. Configure any required SSH keys and run Ansible against hosts:

    ```console
    $ export ANSIBLE_PRIVATE_KEY_FILE=~/.ssh/fcorp/example.pem
    $ ansible all -i environments/oracle/production/example.ini -m ping
    $ ansible-playbook playbooks/example.yml -i environments/oracle/production/example.ini
    ```

## License

Copyright © 2022 FCorp. All rights reserved.
