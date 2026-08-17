# privateRealityVpn

Приватный VPN на **VLESS + TCP + Reality + XTLS Vision** (Xray-core). Bash-скрипты без панелей 3x-ui/Marzban.

**ОС сервера:** Ubuntu 20.04+ (рекомендуется). Минимум VPS: 1 GB RAM, 1 vCPU.

---

## Быстрый старт (IT)

Пути: на сервере `~/privateRealityVpn`, локально `~/projects/privateRealityVpn`.

```bash
cd ~
git clone <URL-репозитория> privateRealityVpn
cd privateRealityVpn
chmod +x installVlessReality.sh makeNewVlessRealityClient.sh revokeClient.sh listClients.sh setListenPort.sh
./installVlessReality.sh
./makeNewVlessRealityClient.sh MyPhone
./listClients.sh
```

Забрать ссылку на свой компьютер:

```bash
mkdir -p ~/projects/privateRealityVpn
scp USER@SERVER_IP:~/client-configs/MyPhone.txt ~/projects/privateRealityVpn/
```

Импорт `vless://...` в клиент — см. [docs/CLIENTS.md](docs/CLIENTS.md).

---

## Какие программы ставить на устройства

| Устройство | Рекомендуемая программа | Запасные варианты |
|------------|-------------------------|-------------------|
| **iPhone / iPad** | **Hiddify** (App Store) | Streisand, V2Box, Shadowrocket (платно) |
| **Samsung / Android** | **Hiddify** (Google Play или APK с GitHub) | v2rayNG, NekoBox |
| **MacBook (macOS)** | **Hiddify** (установщик с GitHub) | V2Box (Mac App Store), Nekoray |
| **Windows (ПК)** | **Hiddify** (`.exe` с GitHub) | v2rayN, Nekoray |

Во всех случаях: скопировать строку `vless://...` из `ИмяКлиента.txt` → **Импорт из буфера** / **Import from clipboard** → подключиться. Подробные ссылки и пошаговые инструкции — в [docs/CLIENTS.md](docs/CLIENTS.md).

---

## Скрипты

| Скрипт | Назначение |
|--------|------------|
| `installVlessReality.sh` | Установка Xray, ключи Reality, firewall, systemd, `reality-server.env` |
| `makeNewVlessRealityClient.sh` | Новый клиент: UUID, `~/client-configs/Имя.txt` и `.json` |
| `revokeClient.sh` | Отзыв клиента по имени или `--uuid` |
| `listClients.sh` | Список клиентов |
| `setListenPort.sh` | Смена порта (по умолчанию 443) |

Повторное имя клиента: по умолчанию **запрещено**; перезапись — `./makeNewVlessRealityClient.sh Имя --force`.

---

## Файл `reality-server.env`

Создаётся на сервере при установке, **не коммитится**. Содержит IP, порт, dest/SNI Reality, ключи. Ключи Reality **не перегенерируются** на каждого клиента.

---

## Совместная работа с OpenVPN

На одном VPS можно держать оба стека:

| | OpenVPN | Reality |
|--|---------|---------|
| Порт | UDP 1194 (пример) | TCP 443 |
| Подсеть NAT | 10.8.0.0/24 | 10.9.0.0/24 |

Порты и подсети не должны пересекаться.

---

## Troubleshooting

1. Время на устройстве — автоматическое.
2. IP и порт в `vless://` совпадают с `reality-server.env`.
3. `sudo systemctl status xray` — active.
4. Firewall: открыт TCP порта из env (обычно 443).
5. Другая сеть (Wi‑Fi / мобильный интернет).
6. Обновить Hiddify / v2rayNG.
7. `./makeNewVlessRealityClient.sh НовоеИмя` и новый импорт.
8. Если в логах Xray: `REALITY: ... handshake did not complete successfully` при dest `www.microsoft.com` — смените Reality dest/SNI (например на `www.cloudflare.com`) и заново импортируйте ссылку с новым `sni=`.

Логи: `sudo journalctl -u xray -n 50 --no-pager`

---

## Безопасность

- Не коммитьте `reality-server.env` и файлы `~/client-configs/*.txt`.
- Передавайте ссылки только по защищённому каналу.
- Отзыв: `./revokeClient.sh ИмяКлиента`.

---

## Клиенты на устройствах

| Устройство | Программы |
|------------|-----------|
| iPhone | Hiddify, Streisand, V2Box, Shadowrocket |
| Samsung | Hiddify, v2rayNG, NekoBox |
| MacBook | Hiddify, V2Box, Nekoray |
| Windows | Hiddify, v2rayN, Nekoray |

Подробно: **[docs/CLIENTS.md](docs/CLIENTS.md)**.

---

## Makefile

Задайте `HOST_VPN1` / `HOST_VPN2` в `Makefile` для быстрого SSH: `make menu`, `make vpn1`.
