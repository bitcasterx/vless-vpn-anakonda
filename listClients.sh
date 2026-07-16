#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/reality-common.sh
source "${SCRIPT_DIR}/lib/reality-common.sh"

CONFIG_FILE="${SCRIPT_DIR}/reality-server.env"

load_reality_env "$CONFIG_FILE"
require_command jq

CLIENT_REGISTRY="${CLIENT_REGISTRY:-$(reality_clients_registry_path)}"
init_clients_registry "$CLIENT_REGISTRY"

CLIENT_COUNT="$(sudo jq '.clients | length' "$CLIENT_REGISTRY")"

if [[ "$CLIENT_COUNT" -eq 0 ]]; then
  echo 'Активных клиентов нет. Создайте: ./makeNewVlessRealityClient.sh ИмяКлиента'
  exit 0
fi

printf '%-20s %-38s %s\n' 'ИМЯ' 'UUID' 'СОЗДАН'
printf '%-20s %-38s %s\n' '----' '----' '------'

sudo jq -r '.clients[] | [.name, .id, .createdAt] | @tsv' "$CLIENT_REGISTRY" | while IFS=$'\t' read -r name uuid created; do
  printf '%-20s %-38s %s\n' "$name" "$uuid" "$created"
done

echo
echo "Всего клиентов: ${CLIENT_COUNT}"
