#!/usr/bin/env bash
#
# install-monitoring-server.sh
# Installs and configures Prometheus, Alertmanager, Node Exporter and Grafana
# on Amazon Linux 2023 and routes alerts to Slack.
#
# Usage:
#   export SLACK_WEBHOOK_URL="https://hooks.slack.com/services/..."
#   sudo -E bash scripts/install-monitoring-server.sh
#
# Alternatively copy .env.example to .env and fill it in.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(dirname "${SCRIPT_DIR}")"
CONFIG_DIR="${REPO_ROOT}/config"

if [[ -f "${REPO_ROOT}/.env" ]]; then
  set -a
  # shellcheck disable=SC1091
  source "${REPO_ROOT}/.env"
  set +a
fi

PROM_VERSION="${PROM_VERSION:-2.55.1}"
ALERT_VERSION="${ALERT_VERSION:-0.27.0}"
AWS_REGION="${AWS_REGION:-ap-south-1}"

log() { printf '\n==> %s\n' "$*"; }

if [[ ${EUID} -ne 0 ]]; then
  echo "Please run as root, preserving env vars: sudo -E $0" >&2
  exit 1
fi
: "${SLACK_WEBHOOK_URL:?SLACK_WEBHOOK_URL is not set (export it or use .env; see .env.example)}"

if [[ "$(uname -m)" != "x86_64" ]]; then
  echo "This script supports x86_64 only (detected: $(uname -m))." >&2
  exit 1
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT

create_user() {
  id -u "$1" &>/dev/null || useradd --system --no-create-home --shell /sbin/nologin "$1"
}

log "Updating OS packages"
dnf -y update

log "Creating service users"
create_user prometheus
create_user alertmanager

log "Installing Prometheus ${PROM_VERSION}"
curl -fsSL "https://github.com/prometheus/prometheus/releases/download/v${PROM_VERSION}/prometheus-${PROM_VERSION}.linux-amd64.tar.gz" \
  | tar -xz -C "${TMP_DIR}"
P_DIR="${TMP_DIR}/prometheus-${PROM_VERSION}.linux-amd64"
install -m 0755 "${P_DIR}/prometheus" "${P_DIR}/promtool" /usr/local/bin/
install -d -o prometheus -g prometheus /etc/prometheus /var/lib/prometheus
cp -r "${P_DIR}/consoles" "${P_DIR}/console_libraries" /etc/prometheus/
install -m 0644 "${CONFIG_DIR}/prometheus/prometheus.yml"  /etc/prometheus/prometheus.yml
install -m 0644 "${CONFIG_DIR}/prometheus/alert.rules.yml" /etc/prometheus/alert.rules.yml
sed -i "s/__AWS_REGION__/${AWS_REGION}/g" /etc/prometheus/prometheus.yml
chown -R prometheus:prometheus /etc/prometheus /var/lib/prometheus

log "Installing Alertmanager ${ALERT_VERSION}"
curl -fsSL "https://github.com/prometheus/alertmanager/releases/download/v${ALERT_VERSION}/alertmanager-${ALERT_VERSION}.linux-amd64.tar.gz" \
  | tar -xz -C "${TMP_DIR}"
A_DIR="${TMP_DIR}/alertmanager-${ALERT_VERSION}.linux-amd64"
install -m 0755 "${A_DIR}/alertmanager" "${A_DIR}/amtool" /usr/local/bin/
install -d -o alertmanager -g alertmanager /etc/alertmanager /var/lib/alertmanager
install -m 0644 -o alertmanager -g alertmanager \
  "${CONFIG_DIR}/alertmanager/alertmanager.yml" /etc/alertmanager/alertmanager.yml
# Keep the webhook out of the config file: store it in a private, owner-only file.
install -m 0600 -o alertmanager -g alertmanager /dev/null /etc/alertmanager/slack_webhook_url
printf '%s' "${SLACK_WEBHOOK_URL}" > /etc/alertmanager/slack_webhook_url

log "Installing systemd units"
install -m 0644 "${CONFIG_DIR}/systemd/prometheus.service"   /etc/systemd/system/prometheus.service
install -m 0644 "${CONFIG_DIR}/systemd/alertmanager.service" /etc/systemd/system/alertmanager.service

log "Installing Node Exporter (local host metrics)"
bash "${SCRIPT_DIR}/install-node-exporter.sh"

log "Installing Grafana"
cat > /etc/yum.repos.d/grafana.repo <<'EOF'
[grafana]
name=Grafana
baseurl=https://rpm.grafana.com
enabled=1
gpgcheck=1
repo_gpgcheck=1
gpgkey=https://rpm.grafana.com/gpg.key
EOF
dnf -y install grafana
install -d /etc/grafana/provisioning/datasources
install -m 0644 "${CONFIG_DIR}/grafana/provisioning/datasources/prometheus.yml" \
  /etc/grafana/provisioning/datasources/prometheus.yml

log "Validating configuration"
/usr/local/bin/promtool check config /etc/prometheus/prometheus.yml
/usr/local/bin/amtool check-config /etc/alertmanager/alertmanager.yml

log "Starting services"
systemctl daemon-reload
systemctl enable --now prometheus alertmanager grafana-server

# Amazon Linux 2023 enforces IMDSv2, so a session token is required.
TOKEN="$(curl -fsS -m 2 -X PUT http://169.254.169.254/latest/api/token \
  -H 'X-aws-ec2-metadata-token-ttl-seconds: 60' || true)"
PUBLIC_IP="$(curl -fsS -m 2 -H "X-aws-ec2-metadata-token: ${TOKEN}" \
  http://169.254.169.254/latest/meta-data/public-ipv4 || echo '<public-ip>')"

cat <<EOF

=========================================
 Installation complete
=========================================
 Prometheus   : http://${PUBLIC_IP}:9090
 Alertmanager : http://${PUBLIC_IP}:9093
 Grafana      : http://${PUBLIC_IP}:3000   (default login admin / admin - change it on first login)
=========================================
EOF
