#!/bin/bash

# Общие функции для скриптов Reality VPN (подключать через source).

reality_default_listen_port() {
  echo '443'
}

reality_default_reality_dest() {
  # www.microsoft.com на Xray 26.3+ часто даёт REALITY handshake fail
  # (TLS Certificate record > 8192). Cloudflare стабильнее.
  echo 'www.cloudflare.com:443'
}

reality_default_reality_sni() {
  echo 'www.cloudflare.com'
}

reality_client_subnet() {
  echo '10.9.0.0/24'
}

reality_xray_config_path() {
  echo '/usr/local/etc/xray/config.json'
}

reality_clients_registry_path() {
  echo '/usr/local/etc/xray/clients-registry.json'
}

reality_client_configs_dir() {
  echo "${HOME}/client-configs"
}

is_valid_port() {
  local port="$1"

  [[ "$port" =~ ^[0-9]+$ ]] && (( port >= 1 && port <= 65535 ))
}

is_valid_ipv4() {
  local ip="$1"
  local octet='(25[0-5]|2[0-4][0-9]|1[0-9]{2}|[1-9]?[0-9])'

  [[ "$ip" =~ ^${octet}\.${octet}\.${octet}\.${octet}$ ]]
}

is_valid_client_name() {
  local name="$1"

  [[ "$name" =~ ^[a-zA-Z0-9_-]+$ ]]
}

load_reality_env() {
  local config_file="$1"

  if [[ ! -f "$config_file" ]]; then
    echo "Ошибка: не найден ${config_file}"
    echo 'Сначала выполните ./installVlessReality.sh на этом сервере.'
    exit 1
  fi

  # shellcheck disable=SC1090
  source "$config_file"

  local required_vars=(
    SERVER_IP
    LISTEN_PORT
    REALITY_DEST
    REALITY_SNI
    REALITY_PRIVATE_KEY
    REALITY_PUBLIC_KEY
    REALITY_SHORT_ID
    XRAY_CONFIG
  )

  local var_name
  for var_name in "${required_vars[@]}"; do
    if [[ -z "${!var_name:-}" ]]; then
      echo "Ошибка: в ${config_file} не задано ${var_name}."
      exit 1
    fi
  done
}

require_command() {
  local cmd="$1"
  local package_hint="${2:-}"

  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Ошибка: не найдена команда ${cmd}."
    if [[ -n "$package_hint" ]]; then
      echo "Установите: ${package_hint}"
    fi
    exit 1
  fi
}

get_ext_interface() {
  local ext_if

  ext_if="$(ip route get 8.8.8.8 2>/dev/null | awk '{print $5; exit}')"

  if [[ -z "$ext_if" ]]; then
    echo 'Ошибка: не удалось определить внешний сетевой интерфейс.'
    exit 1
  fi

  echo "$ext_if"
}

reload_xray() {
  if ! sudo systemctl reload xray 2>/dev/null; then
    sudo systemctl restart xray
  fi

  if ! sudo systemctl is-active --quiet xray; then
    echo 'Ошибка: служба xray не запущена. Проверьте: sudo journalctl -u xray -n 50'
    exit 1
  fi
}

init_clients_registry() {
  local registry_path="$1"

  if [[ ! -f "$registry_path" ]]; then
    echo '{"clients":[]}' | sudo tee "$registry_path" >/dev/null
    sudo chmod 600 "$registry_path"
  fi
}

client_exists_in_registry() {
  local registry_path="$1"
  local client_name="$2"

  sudo jq -e --arg name "$client_name" '.clients[] | select(.name == $name)' "$registry_path" >/dev/null 2>&1
}

build_vless_uri() {
  local uuid="$1"
  local server_ip="$2"
  local listen_port="$3"
  local reality_sni="$4"
  local public_key="$5"
  local short_id="$6"
  local client_name="$7"

  printf 'vless://%s@%s:%s?encryption=none&security=reality&sni=%s&fp=chrome&pbk=%s&sid=%s&type=tcp&flow=xtls-rprx-vision#%s' \
    "$uuid" \
    "$server_ip" \
    "$listen_port" \
    "$reality_sni" \
    "$public_key" \
    "$short_id" \
    "$client_name"
}
