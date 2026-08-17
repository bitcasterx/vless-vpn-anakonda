#!/bin/bash

if [[ "${BASH_SOURCE[0]}" != "$0" ]]; then
  echo 'Ошибка: не запускайте через source/.' >&2
  echo 'Используйте: bash installVlessReality.sh' >&2
  echo 'Иначе при ошибке закроется SSH-сессия.' >&2
  return 1
fi

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/reality-common.sh
source "${SCRIPT_DIR}/lib/reality-common.sh"

CONFIG_FILE="${SCRIPT_DIR}/reality-server.env"
TEMPLATE_CONFIG="${SCRIPT_DIR}/templates/xray-server.json.tpl"
TEMPLATE_SERVICE="${SCRIPT_DIR}/templates/xray.service.tpl"
XRAY_BIN='/usr/local/bin/xray'
XRAY_CONFIG="$(reality_xray_config_path)"
XRAY_CONFIG_DIR="$(dirname "$XRAY_CONFIG")"
CLIENT_REGISTRY="$(reality_clients_registry_path)"
CLIENT_SUBNET="$(reality_client_subnet)"

DEFAULT_LISTEN_PORT="$(reality_default_listen_port)"
DEFAULT_REALITY_DEST="$(reality_default_reality_dest)"
DEFAULT_REALITY_SNI="$(reality_default_reality_sni)"

prompt_server_ip() {
  local input
  local detected_ip

  detected_ip="$(curl -4 -s --max-time 10 ifconfig.me 2>/dev/null || true)"

  while true; do
    if [[ -n "$detected_ip" ]] && is_valid_ipv4 "$detected_ip"; then
      read -r -p "Публичный IP сервера для клиентских ссылок [${detected_ip}]: " input
      SERVER_IP="${input:-$detected_ip}"
    else
      read -r -p 'Публичный IP сервера для клиентских ссылок: ' input
      SERVER_IP="$input"
    fi

    if is_valid_ipv4 "$SERVER_IP"; then
      return 0
    fi

    echo 'Некорректный IPv4. Пример: 185.164.163.51'
  done
}

prompt_listen_port() {
  local input

  while true; do
    read -r -p "Порт VLESS Reality [${DEFAULT_LISTEN_PORT}]: " input
    LISTEN_PORT="${input:-$DEFAULT_LISTEN_PORT}"

    if is_valid_port "$LISTEN_PORT"; then
      return 0
    fi

    echo 'Некорректный порт. Введите число от 1 до 65535.'
  done
}

prompt_reality_dest() {
  local input
  local sni_host

  echo
  echo 'Reality dest/SNI: домен должен отдавать TLS 1.3 на порту 443 и быть доступен с VPS.'
  echo "По умолчанию: dest=${DEFAULT_REALITY_DEST}, SNI=${DEFAULT_REALITY_SNI}"

  read -r -p "Dest для Reality [${DEFAULT_REALITY_DEST}]: " input
  REALITY_DEST="${input:-$DEFAULT_REALITY_DEST}"

  sni_host="${REALITY_DEST%%:*}"

  read -r -p "SNI (serverNames) [${sni_host}]: " input
  REALITY_SNI="${input:-$sni_host}"
}

generate_reality_keys() {
  local key_output
  local private_line
  local public_line

  key_output="$("$XRAY_BIN" x25519)"
  private_line="$(echo "$key_output" | grep -i 'Private' | head -n1)"
  public_line="$(echo "$key_output" | grep -i 'Public' | head -n1)"

  REALITY_PRIVATE_KEY="$(echo "$private_line" | awk '{print $NF}')"
  REALITY_PUBLIC_KEY="$(echo "$public_line" | awk '{print $NF}')"

  if [[ -z "$REALITY_PRIVATE_KEY" ]] || [[ -z "$REALITY_PUBLIC_KEY" ]]; then
    echo 'Ошибка: не удалось сгенерировать ключи Reality (xray x25519).'
    exit 1
  fi
}

generate_short_id() {
  openssl rand -hex 4
}

install_xray_binary() {
  local latest_tag
  local download_url
  local tmp_dir

  latest_tag="$(curl -sL --max-time 20 https://api.github.com/repos/XTLS/Xray-core/releases/latest | jq -r '.tag_name')"

  if [[ -z "$latest_tag" ]] || [[ "$latest_tag" == 'null' ]]; then
    echo 'Ошибка: не удалось получить версию Xray с GitHub.'
    exit 1
  fi

  echo "[*] Установка Xray ${latest_tag}..."

  download_url="https://github.com/XTLS/Xray-core/releases/download/${latest_tag}/Xray-linux-64.zip"
  tmp_dir="$(mktemp -d)"

  curl -fsSL "$download_url" -o "${tmp_dir}/xray.zip"
  unzip -q "${tmp_dir}/xray.zip" -d "$tmp_dir"
  sudo install -m 755 "${tmp_dir}/xray" "$XRAY_BIN"
  rm -rf "$tmp_dir"

  echo "[*] Xray установлен: $($XRAY_BIN version | head -n1)"
}

render_xray_config() {
  sed \
    -e "s/__LISTEN_PORT__/${LISTEN_PORT}/g" \
    -e "s|__REALITY_DEST__|${REALITY_DEST}|g" \
    -e "s/__REALITY_SNI__/${REALITY_SNI}/g" \
    -e "s/__REALITY_PRIVATE_KEY__/${REALITY_PRIVATE_KEY}/g" \
    -e "s/__REALITY_SHORT_ID__/${REALITY_SHORT_ID}/g" \
    "$TEMPLATE_CONFIG"
}

setup_systemd() {
  local service_path='/etc/systemd/system/xray.service'

  sed "s|__XRAY_CONFIG__|${XRAY_CONFIG}|g" "$TEMPLATE_SERVICE" | sudo tee "$service_path" >/dev/null
  sudo systemctl daemon-reload
  sudo systemctl enable xray
  sudo systemctl restart xray
}

setup_firewall_and_nat() {
  local ext_if

  ext_if="$(get_ext_interface)"
  echo "[*] Внешний интерфейс: ${ext_if}"

  sudo sysctl -w net.ipv4.ip_forward=1
  sudo sed -i 's/^#*net.ipv4.ip_forward=.*/net.ipv4.ip_forward=1/' /etc/sysctl.conf
  sudo sysctl -p >/dev/null 2>&1 || true

  sudo iptables -t nat -C POSTROUTING -s "${CLIENT_SUBNET}" -o "$ext_if" -j MASQUERADE 2>/dev/null \
    || sudo iptables -t nat -A POSTROUTING -s "${CLIENT_SUBNET}" -o "$ext_if" -j MASQUERADE

  if ! sudo iptables -C FORWARD -m state --state RELATED,ESTABLISHED -j ACCEPT 2>/dev/null; then
    sudo iptables -A FORWARD -m state --state RELATED,ESTABLISHED -j ACCEPT
  fi

  if ! sudo iptables -C FORWARD -s "${CLIENT_SUBNET}" -j ACCEPT 2>/dev/null; then
    sudo iptables -A FORWARD -s "${CLIENT_SUBNET}" -j ACCEPT
  fi

  if command -v ufw >/dev/null 2>&1; then
    echo '[*] Настройка UFW...'
    sudo ufw allow "${LISTEN_PORT}/tcp" >/dev/null 2>&1 || true
    sudo ufw allow OpenSSH >/dev/null 2>&1 || true
    echo '[*] UFW: открыты TCP '"${LISTEN_PORT}"' и OpenSSH'
  fi

  if command -v netfilter-persistent >/dev/null 2>&1; then
    sudo netfilter-persistent save
  fi
}

save_server_config() {
  cat > "$CONFIG_FILE" <<EOF
SERVER_IP=${SERVER_IP}
LISTEN_PORT=${LISTEN_PORT}
REALITY_DEST=${REALITY_DEST}
REALITY_SNI=${REALITY_SNI}
REALITY_PRIVATE_KEY=${REALITY_PRIVATE_KEY}
REALITY_PUBLIC_KEY=${REALITY_PUBLIC_KEY}
REALITY_SHORT_ID=${REALITY_SHORT_ID}
XRAY_CONFIG=${XRAY_CONFIG}
CLIENT_REGISTRY=${CLIENT_REGISTRY}
EOF

  chmod 600 "$CONFIG_FILE"
  echo "[*] Параметры сохранены в ${CONFIG_FILE}"
}

echo '=== Установка VLESS + Reality + Vision (Xray) ==='

if [[ ! -f "$TEMPLATE_CONFIG" ]]; then
  echo "Ошибка: не найден шаблон ${TEMPLATE_CONFIG}"
  exit 1
fi

prompt_server_ip
prompt_listen_port
prompt_reality_dest

echo
echo "[*] IP: ${SERVER_IP}, порт: ${LISTEN_PORT}"
echo "[*] Reality dest: ${REALITY_DEST}, SNI: ${REALITY_SNI}"
echo

if ! command -v apt-get >/dev/null 2>&1; then
  echo 'Ошибка: нужен Ubuntu/Debian с apt-get.'
  exit 1
fi

export DEBIAN_FRONTEND=noninteractive

sudo apt-get update

if ! command -v debconf-set-selections >/dev/null 2>&1; then
  echo '[*] Установка debconf...'
  sudo apt-get install -y debconf
fi

echo iptables-persistent iptables-persistent/autosave_v4 boolean true | sudo debconf-set-selections
echo iptables-persistent iptables-persistent/autosave_v6 boolean true | sudo debconf-set-selections

sudo apt-get install -y jq curl unzip uuid-runtime openssl iptables-persistent

require_command jq
require_command curl
require_command uuidgen 'sudo apt-get install -y uuid-runtime'

install_xray_binary
generate_reality_keys
REALITY_SHORT_ID="$(generate_short_id)"

sudo mkdir -p "$XRAY_CONFIG_DIR"
render_xray_config | sudo tee "$XRAY_CONFIG" >/dev/null
sudo chmod 600 "$XRAY_CONFIG"

init_clients_registry "$CLIENT_REGISTRY"
mkdir -p "$(reality_client_configs_dir)"

setup_systemd
setup_firewall_and_nat
save_server_config

echo
echo 'Xray с VLESS Reality установлен и запущен.'
echo "Создайте первого клиента: ${SCRIPT_DIR}/makeNewVlessRealityClient.sh ИмяКлиента"
echo "Проверка: sudo systemctl status xray"
