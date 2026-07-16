#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/reality-common.sh
source "${SCRIPT_DIR}/lib/reality-common.sh"

CONFIG_FILE="${SCRIPT_DIR}/reality-server.env"

usage() {
  echo 'Использование: ./setListenPort.sh ПОРТ'
  echo "Текущий порт по умолчанию: $(reality_default_listen_port)"
}

if [[ -z "${1:-}" ]]; then
  usage
  exit 1
fi

NEW_PORT="$1"

if ! is_valid_port "$NEW_PORT"; then
  echo 'Ошибка: порт должен быть числом от 1 до 65535.'
  exit 1
fi

load_reality_env "$CONFIG_FILE"
require_command jq

if [[ "$NEW_PORT" == "$LISTEN_PORT" ]]; then
  echo "Порт уже ${LISTEN_PORT}, изменений нет."
  exit 0
fi

OLD_PORT="$LISTEN_PORT"
TMP_CONFIG="$(mktemp)"

sudo cp "$XRAY_CONFIG" "$TMP_CONFIG"
sudo chmod 644 "$TMP_CONFIG"

jq --argjson port "$NEW_PORT" '.inbounds[0].port = $port' "$TMP_CONFIG" > "${TMP_CONFIG}.new"
mv "${TMP_CONFIG}.new" "$TMP_CONFIG"
sudo cp "$TMP_CONFIG" "$XRAY_CONFIG"
sudo chmod 600 "$XRAY_CONFIG"
rm -f "$TMP_CONFIG"

if command -v ufw >/dev/null 2>&1; then
  sudo ufw allow "${NEW_PORT}/tcp" >/dev/null 2>&1 || true
fi

reload_xray

if grep -q '^LISTEN_PORT=' "$CONFIG_FILE"; then
  sed -i "s/^LISTEN_PORT=.*/LISTEN_PORT=${NEW_PORT}/" "$CONFIG_FILE"
else
  echo "LISTEN_PORT=${NEW_PORT}" >> "$CONFIG_FILE"
fi

echo "Порт изменён: ${OLD_PORT} -> ${NEW_PORT}"
echo 'Важно: пересоздайте или обновите клиентские ссылки (порт в vless://).'
echo "Новые клиенты: ./makeNewVlessRealityClient.sh ИмяКлиента (старые .txt нужно перевыдать вручную или --force)."
