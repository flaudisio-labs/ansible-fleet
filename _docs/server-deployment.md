# Server deployment

## Pré-requisitos

Assegurar que VMs possuem o guest agent:

```bash
sudo apt-get install -q -y qemu-guest-agent
sudo systemctl enable --now qemu-guest-agent.service
```

## Overview

1. Criar VM
1. "Cadastro" de VMs
   1. Cadastro na API de infra
   1. Cadastro no servidor DNS (AdGuardHome)
1. Setup do Ansible

## Criar VM

Quem executa: cliente final (e.g. Atlantis, máquina local, etc).

```bash
cd /path/to/cloud-infrastructure-live/homelab/default/machines/example/

terragrunt apply
```

## Cadastro de VMs

### Cadastro na API de infra

Quem executa: KVM server via cron/timer (e.g. `dell-01`)

```bash
mapfile -t instances < <( virsh list --name | sed '/^$/d' )

for instance in "${instances[@]}" ; do
  hostname="$( virsh guestinfo --hostname --domain "$instance" | sed '/^$/d' )"

  mac_address="$( virsh ... --domain "$instance$" | grep 'mac-address' | ... )"

  ip_address="$( arp-scan --plain --format='${mac},${ip}' --localnet | grep "$mac_address$" | cut -d ',' -f 2 | sort -u )"

  curl_opts=( -sS -H "Content-type: application/json" -H "Authorization: Basic <TOKEN>" )

  curl "${curl_opts[@]}" -X POST \
    http://infra.home.flaudisio.com/api/instances:create \
    -d "{\"hostname\": \"${hostname}$\", \"macAddress\": \"${mac_address}$\", \"ipAddress\": \"${ip_address}$\"}"
done
```

### Cadastro no servidor DNS (AdGuardHome)

```bash
instance_fqdn="${hostname}.home.flaudisio.cloud"

curl_opts=( -sS -H "Content-type: application/json" -H "Authorization: Basic <TOKEN>" )

curl "${curl_opts[@]}" -X POST \
  http://192.168.3.101:8087/control/rewrite/add \
  -d "{\"domain\": \"${instance_fqdn}\", \"answer\": \"${ip_address}$\"}"
```

## Setup do Ansible

Arquivo de inventário (e.g. `inventories/homelab/servers.ini`):

```ini
(...)
[nomad_clients]
<hostname>  ansible_host=<instance_fqdn>
```

## Ideias

Plugin de inventário do Ansible para usar a API de infraestrutura diretamente.

Exemplo de inventário:

```yaml
# Arquivo: inventories/homelab/servers.yml
plugin: ftlabs.infra.compute
api_endpoint: http://infra.home.flaudisio.cloud
group_tags:
  - service-name
filter_tags:
  service-name: nomad-clients
```

Inventário equivalente (INI):

```ini
[<service_name>]
<hostname>  ansible_host=<instance_fqdn>
```

Exemplo:

```ini
[nomad_clients]
nomad-client-01  ansible_host=nomad-client-01.home.flaudisio.cloud
```
