#!/usr/bin/env bash
#
# install-node-exporter.sh
# Installs Prometheus Node Exporter as a systemd service.
# Run on every server you want to monitor (and on the monitoring server itself).
#
# Usage: sudo bash scripts/install-node-exporter.sh
set -euo pipefail

NODE_VERSION="${NODE_VERSION:-1.11.1}"

if [[ ${EUID} -ne 0 ]]; then
  echo "Please run as root: sudo $0" >&2
  exit 1
fi

if [[ "$(uname -m)" != "x86_64" ]]; then
  echo "This script supports x86_64 only (detected: $(uname -m))." >&2
  exit 1
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT

echo "==> Downloading node_exporter ${NODE_VERSION}"
curl -fsSL "https://github.com/prometheus/node_exporter/releases/download/v${NODE_VERSION}/node_exporter-${NODE_VERSION}.linux-amd64.tar.gz" \
  | tar -xz -C "${TMP_DIR}"

id -u node_exporter &>/dev/null || useradd --system --no-create-home --shell /sbin/nologin node_exporter
install -m 0755 -o node_exporter -g node_exporter \
  "${TMP_DIR}/node_exporter-${NODE_VERSION}.linux-amd64/node_exporter" /usr/local/bin/node_exporter

cat > /etc/systemd/system/node_exporter.service <<'EOF'
[Unit]
Description=Prometheus Node Exporter
Wants=network-online.target
After=network-online.target

[Service]
User=node_exporter
Group=node_exporter
ExecStart=/usr/local/bin/node_exporter
Restart=always

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now node_exporter
systemctl --no-pager --lines=0 status node_exporter
echo "==> Node Exporter is listening on :9100"
