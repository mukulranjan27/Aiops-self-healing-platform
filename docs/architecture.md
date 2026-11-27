# Architecture

![Architecture](images/architecture.png)

## Data flow

1. **Node Exporter** on each Linux server exposes host metrics on port 9100.
2. **Prometheus** discovers EC2 instances tagged `monitor=node_server`, scrapes them every 15 s and evaluates the alert rules.
3. Firing alerts are sent to **Alertmanager**, which groups and routes them.
4. Alertmanager posts formatted notifications to **Slack**.
5. **Grafana** queries Prometheus for dashboards.

## Implemented components

| Component | Port | Purpose |
|---|---|---|
| Prometheus | 9090 | Metrics storage, PromQL, alert evaluation |
| Alertmanager | 9093 | Alert grouping, routing, Slack delivery |
| Grafana | 3000 | Dashboards |
| Node Exporter | 9100 | Host metrics (CPU, memory, disk, network) |

## Alert rules

| Alert | Condition | For | Severity |
|---|---|---|---|
| InstanceDown | `up == 0` | 1m | critical |
| HighCPUUsage | CPU > 80% | 5m | warning |
| HighMemoryUsage | Memory > 80% | 5m | warning |
| HighDiskUsage | Disk > 80% | 5m | warning |

## Target platform (planned)

The diagram's AIOps engine extends the pipeline: Alertmanager webhook → Flask engine → SSH evidence collection → RAG runbook retrieval (ChromaDB) → OpenAI root cause analysis → auto-remediation → recovery verification → Slack incident report. See the [Roadmap](../README.md#roadmap).
