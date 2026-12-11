# server-health-check

A read-only health report for an Ubuntu/Debian VPS, in one bash script.
It changes nothing on the system — it only collects:

- host, OS, kernel, uptime and CPU count
- load average and memory (with a warning when < 10% RAM is available)
- root filesystem usage (warning above 85%)
- failed systemd services
- listening TCP/UDP ports
- number of pending package updates
- failed SSH password attempts in the last 24 hours (warning above 50)
- top processes by memory

## Usage

```bash
sudo bash server-health-check.sh

# for cron/monitoring: exit 1 when any warning is found
sudo bash server-health-check.sh --strict
```

Output is plain text. It is meant for quick triage and for attaching to a
support ticket — note that it prints the hostname and listening ports, so
remove anything you do not want to share before pasting it somewhere public.

## Türkçe özet

Ubuntu/Debian VPS için salt-okunur sağlık raporu: yük, bellek, disk, failed
servisler, dinleyen portlar, bekleyen güncellemeler ve son 24 saatteki başarısız
SSH giriş denemeleri. Sistemde değişiklik yapmaz. `--strict` uyarı varsa
`exit 1` verir (cron izleme için).

## License

MIT
