# Troubleshooting

| Symptom | Check / Fix |
|---|---|
| No targets discovered | `aws ec2 describe-instances --region <region> --filters Name=tag:monitor,Values=node_server`; confirm the IAM role and tag |
| Targets DOWN | Security group must allow 9100 from the monitoring server; `systemctl status node_exporter` |
| No Slack messages | `journalctl -u alertmanager -n 50`; verify `/etc/alertmanager/slack_webhook_url` contains a valid URL |
| Rules not loading | `promtool check rules /etc/prometheus/alert.rules.yml`, then `sudo systemctl reload prometheus` |
| Script fails with `$'\r': command not found` | Windows line endings: run `sed -i 's/\r$//' scripts/*.sh` (the repo's `.gitattributes` prevents this) |
| Alertmanager won't start | `journalctl -u alertmanager`; run `amtool check-config /etc/alertmanager/alertmanager.yml` |

## Grafana repository errors

```bash
sudo rm -f /etc/yum.repos.d/*grafana*
sudo dnf clean all && sudo rm -rf /var/cache/dnf

sudo tee /etc/yum.repos.d/grafana.repo >/dev/null <<'EOF'
[grafana]
name=Grafana
baseurl=https://rpm.grafana.com
enabled=1
gpgcheck=1
repo_gpgcheck=1
gpgkey=https://rpm.grafana.com/gpg.key
EOF

sudo dnf makecache && sudo dnf install -y grafana
```
