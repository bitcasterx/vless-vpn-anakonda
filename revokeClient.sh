#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/reality-common.sh
source "${SCRIPT_DIR}/lib/reality-common.sh"

CONFIG_FILE="${SCRIPT_DIR}/reality-server.env"

usage() {
  echo 'Использование: ./revokeClient.sh ИмяКлиента'
  echo '              ./revokeClient.sh --uuid UUID'
}

if [[ -z "${1:-}" ]]; then
  usage
  exit 1
fi

load_reality_env "$CONFIG_FILE"
require_command jq

CLIENT_REGISTRY="${CLIENT_REGISTRY:-$(reality_clients_registry_path)}"
OUTPUT_DIR="$(reality_client_configs_dir)"
SEARCH_BY_UUID=false
CLIENT_IDENTIFIER="$1"

if [[ "$1" == '--uuid' ]]; then
  if [[ -z "${2:-}" ]]; then
    echo 'Ошибка: укажите UUID после --uuid'
    exit 1
  fi

  SEARCH_BY_UUID=true
  CLIENT_IDENTIFIER="$2"
fi

init_clients_registry "$CLIENT_REGISTRY"

if [[ "$SEARCH_BY_UUID" == true ]]; then
  CLIENT_NAME="$(sudo jq -r --arg id "$CLIENT_IDENTIFIER" '.clients[] | select(.id == $id) | .name' "$CLIENT_REGISTRY" | head -n1)"

  if [[ -z "$CLIENT_NAME" ]]; then
    echo "Ошибка: клиент с UUID ${CLIENT_IDENTIFIER} не найден."
    exit 1
  fi
else
  CLIENT_NAME="$CLIENT_IDENTIFIER"

  if ! is_valid_client_name "$CLIENT_NAME"; then
    echo 'Ошибка: имя клиента — только латиница, цифры, _ и -'
    exit 1
  fi

  if ! client_exists_in_registry "$CLIENT_REGISTRY" "$CLIENT_NAME"; then
    echo "Ошибка: клиент «${CLIENT_NAME}» не найден."
    exit 1
  fi
fi

CLIENT_UUID="$(sudo jq -r --arg name "$CLIENT_NAME" '.clients[] | select(.name == $name) | .id' "$CLIENT_REGISTRY" | head -n1)"
TMP_CONFIG="$(mktemp)"

sudo cp "$XRAY_CONFIG" "$TMP_CONFIG"
sudo chmod 644 "$TMP_CONFIG"

jq \
  --arg name "$CLIENT_NAME" \
  '.inbounds[0].settings.clients |= map(select(.email != $name))' \
  "$TMP_CONFIG" > "${TMP_CONFIG}.new"

mv "${TMP_CONFIG}.new" "$TMP_CONFIG"
sudo cp "$TMP_CONFIG" "$XRAY_CONFIG"
sudo chmod 600 "$XRAY_CONFIG"
rm -f "$TMP_CONFIG"

sudo jq \
  --arg name "$CLIENT_NAME" \
  '.clients |= map(select(.name != $name))' \
  "$CLIENT_REGISTRY" | sudo tee "${CLIENT_REGISTRY}.tmp" >/dev/null

sudo mv "${CLIENT_REGISTRY}.tmp" "$CLIENT_REGISTRY"
sudo chmod 600 "$CLIENT_REGISTRY"

rm -f "${OUTPUT_DIR}/${CLIENT_NAME}.txt" "${OUTPUT_DIR}/${CLIENT_NAME}.json"

reload_xray

echo "Клиент «${CLIENT_NAME}» отозван (UUID: ${CLIENT_UUID})."
echo 'Старая ссылка vless:// больше не действует.'
