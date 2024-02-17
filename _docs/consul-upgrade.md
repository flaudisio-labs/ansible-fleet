# Consul cluster upgrade

Overview:

- Prepare
- Upgrade servers and make sure the cluster is OK
- Upgrade clients and check workload health

## Preparation

Double-check the related documentation and upgrade paths:

- https://developer.hashicorp.com/consul/install
- https://developer.hashicorp.com/consul/docs/upgrading
- https://developer.hashicorp.com/consul/docs/upgrading/instructions
- https://developer.hashicorp.com/consul/docs/upgrading/instructions/general-process

## Upgrade servers

Disable `ansible-runner` executions:

```console
$ ansible all -i inventories/homelab/production/nomad-01-servers.ini -m shell -a 'touch /etc/ansible-runner/skip-run'
```

Change version of servers in `inventories/homelab/production/group_vars/nomad_01_servers/main.yml`:

```yaml
consul_version: 1.17.3
```

Double-check if all raft peers are OK and find out the leader:

```console
$ ansible all -i inventories/homelab/production/nomad-01-servers.ini -m shell -a 'consul operator raft list-peers ; echo .'
nomad-01-server-02 | CHANGED | rc=0 >>
Node                ID                                    Address             State     Voter  RaftProtocol  Commit Index  Trails Leader By
nomad-01-server-01  91084e82-a25d-17e1-6175-2f9d8d9d2e73  192.168.1.111:8300  follower  true   3             582384        0 commits
nomad-01-server-02  efeb9bbf-54bc-6021-653a-b0f37b3740fb  192.168.1.112:8300  leader    true   3             582384        -
nomad-01-server-03  03db1d15-4647-09af-e2cb-44649f902427  192.168.1.113:8300  follower  true   3             582384        0 commits
.
...omitted
```

The leader agent **must be leaved for last**. In this example, it's the `nomad-01-server-02` node.

For each node:

1. Upgrade the Consul binary and restart the service:

    ```console
    $ ansible-playbook -i inventories/homelab/production/nomad-01-servers.ini playbooks/homelab/role-nomad-01-servers.yml -t consul --diff -l nomad-01-server-03
    ```

1. Check if the node is in sync with the cluster:

    ```console
    $ ansible all -i inventories/homelab/production/nomad-01-servers.ini -m shell -a 'consul info | grep -E "commit_index|last_log_index" ; echo .'
    ```

1. Check if all cluster members are OK:

    ```console
    $ ansible all -i inventories/homelab/production/nomad-01-servers.ini -m shell -a 'consul members ; echo .'
    ```

1. Check if raft status is OK:

    ```console
    $ ansible all -i inventories/homelab/production/nomad-01-servers.ini -m shell -a 'consul operator raft list-peers ; echo .'
    ```

## Upgrade clients

Change version of clients in `inventories/homelab/production/group_vars/nomad_01_clients/main.yml`:

```yaml
consul_version: 1.17.3
```

For each client node, run a similar process of servers:

```console
$ ansible all -i inventories/homelab/production/nomad-01-clients.ini -m shell -a 'touch /etc/ansible-runner/skip-run'

$ ansible-playbook -i inventories/homelab/production/nomad-01-clients.ini playbooks/homelab/role-nomad-01-clients.yml -t consul --diff -l nomad-01-client-01

$ ansible all -i inventories/homelab/production/nomad-01-servers.ini -m shell -a 'consul members ; echo .'
```

## Post-upgrade steps

Re-enable `ansible-runner`:

```console
$ ansible all -i inventories/homelab/production/nomad-01-servers.ini -m shell -a 'rm -fv /etc/ansible-runner/skip-run'
$ ansible all -i inventories/homelab/production/nomad-01-clients.ini -m shell -a 'rm -fv /etc/ansible-runner/skip-run'
```

Update the [.tool-versions file](https://github.com/fcorp-team/nomad-config-live/blob/main/.tool-versions) accordingly in
Nomad Configuration Live repository.
