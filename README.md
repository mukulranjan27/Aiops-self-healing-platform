<div align="center">

# AIOps Self-Healing Platform

**Monitoring & alerting foundation: Prometheus · Alertmanager · Grafana · Node Exporter · Slack, deployed with a single script**

[![Lint](https://github.com/mukulranjan27/Aiops-self-healing-platform/actions/workflows/lint.yml/badge.svg)](https://github.com/mukulranjan27/Aiops-self-healing-platform/actions/workflows/lint.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
![Platform](https://img.shields.io/badge/Amazon%20Linux-2023-orange)
![Prometheus](https://img.shields.io/badge/Prometheus-2.55.1-E6522C)

</div>

## Overview

A production-style monitoring and alerting stack for AWS EC2. Prometheus **automatically discovers** servers by EC2 tag, collects CPU, memory, disk and network metrics, evaluates alert rules, and Alertmanager delivers grouped, readable incident notifications to **Slack**. Grafana provides real-time dashboards.

This is the monitoring and alerting foundation for a larger **AI-powered self-healing AIOps platform** (see [Architecture](#architecture) and [Roadmap](#roadmap)).

## Architecture

![Architecture](docs/images/architecture.png)

> The diagram shows the full target platform. See [Project status](#project-status) for what is implemented in this repository today.

## Project status

| Layer | Status |
|---|---|
| Data collection (Node Exporter, EC2 service discovery) | ✅ Implemented |
| Monitoring & alerting (Prometheus, Alertmanager, Slack) | ✅ Implemented |
| Visualization (Grafana, auto-provisioned datasource) | ✅ Implemented |
| AIOps engine (Flask webhook, SSH evidence, OpenAI RCA, RAG/ChromaDB, auto-remediation) | 🚧 Planned, see [Roadmap](#roadmap) |

## Features

- One-command installer for the whole stack on Amazon Linux 2023
- Zero-config target discovery via the EC2 tag `monitor=node_server`
- Alert rules for instance down, high CPU, high memory and high disk usage
- Slack notifications with grouping, resolved messages and rich templates
- Secrets kept out of config files (webhook stored in a `0600` file)
- Dedicated unprivileged system users and systemd services with auto-restart
- CI pipeline validating shell scripts, YAML, Prometheus rules and Alertmanager config

## Tech stack

| Layer | Technology |
|---|---|
| Metrics collection | Node Exporter |
| Monitoring & storage | Prometheus (EC2 service discovery) |
| Alerting | Alertmanager → Slack |
| Visualization | Grafana |
| Infrastructure | AWS EC2, IAM, Amazon Linux 2023 |
| Automation | Bash, systemd, GitHub Actions |

## Repository structure

```text
Aiops-self-healing-platform/
├── config/
│   ├── prometheus/          # prometheus.yml, alert.rules.yml
│   ├── alertmanager/        # alertmanager.yml (Slack routing)
│   ├── grafana/provisioning # datasource auto-provisioning
│   ├── systemd/             # service unit files
│   └── iam/                 # least-privilege IAM policy for EC2 discovery
├── docs/                    # architecture, implementation guide, troubleshooting
├── scripts/
│   ├── install-monitoring-server.sh
│   └── install-node-exporter.sh
├── .github/workflows/       # CI
├── .env.example
└── README.md
```

## Prerequisites

- **Monitoring server:** Amazon Linux 2023 (x86_64), 2 vCPU / 4 GB+ RAM, with an IAM role allowing `ec2:DescribeInstances` ([policy](config/iam/prometheus-ec2-sd-policy.json))
- **Target servers:** any Linux EC2 instance tagged `monitor = node_server`
- **Slack:** an [Incoming Webhook URL](https://api.slack.com/messaging/webhooks)
- **Security groups:** 9100 open **only** from the monitoring server; 9090 / 9093 / 3000 open only to your IP

Detailed walkthrough: [docs/implementation-guide.md](docs/implementation-guide.md)

## Quick start

**1. On the monitoring server**

```bash
git clone https://github.com/mukulranjan27/Aiops-self-healing-platform.git
cd Aiops-self-healing-platform

export SLACK_WEBHOOK_URL="https://hooks.slack.com/services/<your-webhook-path>"
export AWS_REGION="ap-south-1"
sudo -E bash scripts/install-monitoring-server.sh
```

**2. On every target server**

```bash
git clone https://github.com/mukulranjan27/Aiops-self-healing-platform.git
cd Aiops-self-healing-platform
sudo bash scripts/install-node-exporter.sh
```

**3. Verify**

| Component | URL | Check |
|---|---|---|
| Prometheus | `http://<server-ip>:9090` | Status → Targets: all instances **UP** |
| Alertmanager | `http://<server-ip>:9093` | Alerts appear here when firing |
| Grafana | `http://<server-ip>:3000` | Login `admin` / `admin` (change immediately); Prometheus datasource is pre-configured |

## Testing the alerts

```bash
# InstanceDown (fires after ~1 min): on a target server
sudo systemctl stop node_exporter

# HighCPUUsage (fires after ~5 min)
sudo dnf install -y stress-ng && stress-ng --cpu 0 --timeout 600s
```

You should see the alert go **Pending → Firing** in Prometheus and a message in Slack. To demo faster, temporarily lower the thresholds in `/etc/prometheus/alert.rules.yml`, then:

```bash
promtool check rules /etc/prometheus/alert.rules.yml
sudo systemctl reload prometheus
```

## Configuration

| Variable | Default | Description |
|---|---|---|
| `SLACK_WEBHOOK_URL` | *(required)* | Slack incoming webhook |
| `AWS_REGION` | `ap-south-1` | Region used for EC2 service discovery |
| `PROM_VERSION` | `2.55.1` | Prometheus version |
| `ALERT_VERSION` | `0.27.0` | Alertmanager version |
| `NODE_VERSION` | `1.11.1` | Node Exporter version |

## Security notes

- Never commit `.env` or webhook URLs. If a webhook is ever exposed, revoke it in Slack and create a new one.
- Restrict inbound security-group rules; Prometheus runs with `--web.enable-lifecycle` and has no built-in authentication.
- Use the scoped IAM policy in `config/iam/` instead of Administrator access.
- Change the default Grafana password on first login.
- Enable **Settings → Code security → Secret scanning + Push protection** on the GitHub repo.
- Load API keys (OpenAI, Slack, SSH) from environment variables only, never from source files.

## Roadmap

- [ ] Flask AIOps engine receiving Alertmanager webhooks
- [ ] SSH-based evidence collection (top, free, df, journalctl)
- [ ] OpenAI GPT-4o root cause analysis
- [ ] RAG over operational runbooks with ChromaDB
- [ ] Auto-remediation (e.g. restart Nginx) with recovery verification
- [ ] AI-generated incident reports in Slack
- [ ] Terraform for the monitoring server

## Documentation

- [Architecture](docs/architecture.md)
- [Implementation guide](docs/implementation-guide.md)
- [Troubleshooting](docs/troubleshooting.md)
- [Changelog](CHANGELOG.md) · [Contributing](CONTRIBUTING.md)

## License

Released under the [MIT License](LICENSE).

## Author

**Mukul Ranjan** · [GitHub](https://github.com/mukulranjan27)
