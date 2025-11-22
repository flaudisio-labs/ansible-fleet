# AdGuard Home - API usage

cURL default options:

```bash
curl_opts=( -sS -H "Content-type: application/json" -H "Authorization: Basic $( cat ~/.sec/fcorp/homelab/adguardhome-auth.txt )" )
```

Basic tests:

```bash
curl "${curl_opts[@]}" http://10.10.10.10:8087/control/clients | jq

curl "${curl_opts[@]}" http://10.10.10.10:8087/control/rewrite/list | jq
```

Managing custom DNS entries:

```bash
# Adding
curl "${curl_opts[@]}" http://10.10.10.10:8087/control/rewrite/add -X POST -d '{"domain": "example.com", "answer": "127.0.0.1"}'

# Removing
curl "${curl_opts[@]}" http://10.10.10.10:8087/control/rewrite/delete -X POST -d '{"domain": "example.com", "answer": "127.0.0.1"}'
```

## References

- https://github.com/AdguardTeam/AdGuardHome/wiki/Configuration#password-reset
