# Implementation Guide

## 1. Provision AWS resources

**Monitoring server**
- Amazon Linux 2023, `c7i-flex.large` (or similar), 30 GB disk
- Attach an IAM role with [`config/iam/prometheus-ec2-sd-policy.json`](../config/iam/prometheus-ec2-sd-policy.json)
- Security group: inbound 9090, 9093, 3000 from **your IP only**

**Target servers (e.g. `test1`, `test2`)**
- Amazon Linux 2023, `t3.micro`
- Tag: `monitor = node_server`
- Security group: inbound 9100 **from the monitoring server's security group only**

## 2. Create a Slack webhook

1. Create a channel for alerts in Slack.
2. Go to <https://api.slack.com/apps> → **Create New App** → **From scratch**.
3. **Incoming Webhooks** → activate → **Add New Webhook to Workspace** → pick the channel.
4. Copy the webhook URL. Treat it as a secret.

## 3. Install the monitoring server

```bash
git clone https://github.com/mukulranjan27/Aiops-self-healing-platform.git
cd Aiops-self-healing-platform
export SLACK_WEBHOOK_URL="<your-webhook>"
sudo -E bash scripts/install-monitoring-server.sh
```

## 4. Install Node Exporter on targets

```bash
sudo bash scripts/install-node-exporter.sh
```

## 5. Verify

- Prometheus → **Status → Targets**: every tagged instance is **UP**
- Prometheus → **Alerts**: rules are listed (green = inactive, yellow = pending, red = firing)
- Alertmanager shows active alerts
- Slack receives notifications
- Grafana → **Connections → Data sources**: Prometheus is already configured. Import a dashboard (e.g. ID `1860`, Node Exporter Full).

## 6. Changing alert rules

```bash
sudo vi /etc/prometheus/alert.rules.yml
promtool check rules /etc/prometheus/alert.rules.yml
sudo systemctl reload prometheus
```

Config locations: Prometheus `/etc/prometheus/`, Alertmanager `/etc/alertmanager/`.
