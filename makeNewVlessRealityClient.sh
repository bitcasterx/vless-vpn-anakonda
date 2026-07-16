#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/reality-common.sh
source "${SCRIPT_DIR}/lib/reality-common.sh"

CONFIG_FILE="${SCRIPT_DIR}/reality-server.env"
FORCE_OVERWRITE=false

usage() {
  echo 'Использование: ./makeNewVlessRealityClient.sh ИмяКлиента [--force]'
  echo '  --force  перезаписать существующего клиента с тем же именем'
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --force)
      FORCE_OVERWRITE=true
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      break
      ;;
  esac
done

if [[ -z "${1:-}" ]]; then
  read -r -p 'Введите имя клиента: ' CLIENT_NAME
else
  CLIENT_NAME="$1"
fi

if ! is_valid_client_name "$CLIENT_NAME"; then
  echo 'Ошибка: имя клиента — только латиница, цифры, _ и -'
  exit 1
fi

load_reality_env "$CONFIG_FILE"
require_command jq
require_command uuidgen 'sudo apt-get install -y uuid-runtime'

CLIENT_REGISTRY="${CLIENT_REGISTRY:-$(reality_clients_registry_path)}"
OUTPUT_DIR="$(reality_client_configs_dir)"
CLIENT_TXT="${OUTPUT_DIR}/${CLIENT_NAME}.txt"
CLIENT_JSON="${OUTPUT_DIR}/${CLIENT_NAME}.json"
TMP_CONFIG="$(mktemp)"

init_clients_registry "$CLIENT_REGISTRY"

if client_exists_in_registry "$CLIENT_REGISTRY" "$CLIENT_NAME"; then
  if [[ "$FORCE_OVERWRITE" != true ]]; then
    echo "Ошибка: клиент «${CLIENT_NAME}» уже существует."
    echo 'Используйте --force для перезаписи или другое имя.'
    exit 1
  fi

  echo "[*] Перезапись клиента «${CLIENT_NAME}»..."
  "${SCRIPT_DIR}/revokeClient.sh" "$CLIENT_NAME"
fi

CLIENT_UUID="$(uuidgen | tr '[:upper:]' '[:lower:]')"
CREATED_AT="$(date -u +"%Y-%m-%dT%H:%M:%SZ")"

sudo cp "$XRAY_CONFIG" "$TMP_CONFIG"
sudo chmod 644 "$TMP_CONFIG"

jq \
  --arg id "$CLIENT_UUID" \
  --arg name "$CLIENT_NAME" \
  --arg flow 'xtls-rprx-vision' \
  '.inbounds[0].settings.clients += [{"id": $id, "email": $name, "flow": $flow}]' \
  "$TMP_CONFIG" > "${TMP_CONFIG}.new"

mv "${TMP_CONFIG}.new" "$TMP_CONFIG"
sudo cp "$TMP_CONFIG" "$XRAY_CONFIG"
sudo chmod 600 "$XRAY_CONFIG"
rm -f "$TMP_CONFIG"

sudo jq \
  --arg name "$CLIENT_NAME" \
  --arg id "$CLIENT_UUID" \
  --arg created "$CREATED_AT" \
  '.clients += [{"name": $name, "id": $id, "createdAt": $created}]' \
  "$CLIENT_REGISTRY" | sudo tee "${CLIENT_REGISTRY}.tmp" >/dev/null

sudo mv "${CLIENT_REGISTRY}.tmp" "$CLIENT_REGISTRY"
sudo chmod 600 "$CLIENT_REGISTRY"

reload_xray

VLESS_URI="$(build_vless_uri \
  "$CLIENT_UUID" \
  "$SERVER_IP" \
  "$LISTEN_PORT" \
  "$REALITY_SNI" \
  "$REALITY_PUBLIC_KEY" \
  "$REALITY_SHORT_ID" \
  "$CLIENT_NAME")"

mkdir -p "$OUTPUT_DIR"
printf '%s\n' "$VLESS_URI" > "$CLIENT_TXT"

cat > "$CLIENT_JSON" <<EOF
{
  "type": "vless",
  "tag": "${CLIENT_NAME}",
  "server": "${SERVER_IP}",
  "server_port": ${LISTEN_PORT},
  "uuid": "${CLIENT_UUID}",
  "flow": "xtls-rprx-vision",
  "tls": {
    "enabled": true,
    "server_name": "${REALITY_SNI}",
    "utls": {
      "enabled": true,
      "fingerprint": "chrome"
    },
    "reality": {
      "enabled": true,
      "public_key": "${REALITY_PUBLIC_KEY}",
      "short_id": "${REALITY_SHORT_ID}"
    }
  },
  "packet_encoding": "xudp"
}
EOF

chmod 600 "$CLIENT_TXT" "$CLIENT_JSON"

echo "Клиент создан: ${CLIENT_NAME}"
echo "UUID: ${CLIENT_UUID}"
echo "Ссылка: ${CLIENT_TXT}"
echo
echo 'Скопируйте vless:// на устройство (scp или защищённый канал).'
echo "Пример scp (на локальной машине): scp USER@${SERVER_IP}:~/client-configs/${CLIENT_NAME}.txt ./"
