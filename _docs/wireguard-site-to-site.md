# WireGuard site-to-site

Redes:

- **Túnel:** 10.253.253.0/30
- **Homelab:** 10.10.10.0/24
- **AWS tests:** 172.31.0.0/16

## Server 1 - homelab

Chaves:

```console
# tail /etc/wireguard/s2s/*
==> /etc/wireguard/s2s/private.key <==
0A5vyK9mIavzcnS9zoeJPXCcKcOZ9mAdvX3+SERVER1=

==> /etc/wireguard/s2s/public.key <==
dQ71ynQCBrj6E8GIGJwzCbWW6+7qV8lbFnU+SERVER1=
```

Configuração - `/etc/wireguard/wg-s2s.conf`:

```ini
[Interface]
PrivateKey = 0A5vyK9mIavzcnS9zoeJPXCcKcOZ9mAdvX3+SERVER1=
Address = 10.253.253.1/30
ListenPort = 62880

# Peer - AWS tests
[Peer]
PublicKey = 9ZZppaFlHMq9uRALZ8wUuHUQMkNhAQFFDkU+SERVER2=
AllowedIPs = 10.253.253.2/32,172.31.0.0/16
Endpoint = 54.197.85.208:51820
```

## Server 2 - AWS tests

Chaves:

```console
# tail /etc/wireguard/s2s/*
==> /etc/wireguard/s2s/private.key <==
sJgjAYsr+28I8BfGi2O9X//YkQeAafNbAaA+SERVER2=

==> /etc/wireguard/s2s/public.key <==
9ZZppaFlHMq9uRALZ8wUuHUQMkNhAQFFDkU+SERVER2=
```

Configuração - `/etc/wireguard/wg-s2s.conf`:

```ini
[Interface]
PrivateKey = sJgjAYsr+28I8BfGi2O9X//YkQeAafNbAaA+SERVER2=
Address = 10.253.253.2/30
ListenPort = 51820

# Peer - Homelab
[Peer]
PublicKey = dQ71ynQCBrj6E8GIGJwzCbWW6+7qV8lbFnU+SERVER1=
AllowedIPs = 10.253.253.1/32,10.10.10.0/24
Endpoint = vpn-lab.corp.flaudisio.com:62880
```
