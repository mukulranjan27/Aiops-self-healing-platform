# Changelog

All notable changes to this project are documented here.
Format based on [Keep a Changelog](https://keepachangelog.com/), versioning follows [SemVer](https://semver.org/).

## [1.0.0] - 2026-11-27

### Added
- One-command installer for Prometheus, Alertmanager, Node Exporter and Grafana on Amazon Linux 2023.
- Prometheus EC2 service discovery (tag `monitor=node_server`).
- Alert rules: InstanceDown, HighCPUUsage, HighMemoryUsage, HighDiskUsage.
- Alertmanager to Slack routing with grouped, templated notifications.
- Standalone Node Exporter installer for target servers.
- Grafana Prometheus datasource provisioning.
- GitHub Actions lint pipeline (ShellCheck, yamllint, promtool, amtool).

### Fixed (compared with the original scripts)
- Alertmanager webhook variable typo (`SLACK_WEB` vs `SLACK_WEBHOOK_URL`).
- Alertmanager data directory ownership (service could not write its storage).
- Public IP lookup now works with IMDSv2 (default on Amazon Linux 2023).
- Windows (CRLF) line endings removed from shell scripts.
- Alert thresholds restored to production values (original used 10% for testing).
- Webhook is stored in a 0600 file instead of being embedded in the config.
