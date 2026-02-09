# AdGuard Home - Password reset

Generate password(s) via `htpasswd`:

```console
$ sudo apt install apache2-utils

$ htpasswd -B -C 10 -n -b admin SomePassword@123
admin:$2y$10$.BgNoqpbpszEbblvSUHei.eHKE6fJyAWJc.lbU2JSgof8A4zw5MeW

$ htpasswd -B -C 10 -n -b api AnotherPassword@456
api:$2y$10$.zA/PzaBJ1H0y4UQhwk53eHbF6MZV/2XNjqfzaMUmu8UhSGp2zeyW
```

Update the AdGuard configuration in OpenWRT:

```console
$ ssh root@10.10.10.10

# cat /etc/adguardhome.yaml
users:
  - name: admin
    password: $2y$10$.BgNoqpbpszEbblvSUHei.eHKE6fJyAWJc.lbU2JSgof8A4zw5MeW
  - name: api
    password: $2y$10$.zA/PzaBJ1H0y4UQhwk53eHbF6MZV/2XNjqfzaMUmu8UhSGp2zeyW
(...)
```

Restart the service:

```console
# service adguardhome restart

# service adguardhome status
running
```

## References

- https://github.com/AdguardTeam/AdGuardHome/wiki/Configuration#password-reset
