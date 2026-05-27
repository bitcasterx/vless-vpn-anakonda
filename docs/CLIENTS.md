# Клиенты для подключения

Сервер выдаёт ссылку **`vless://...`** или QR (можно сгенерировать на https://qr-code-generator.com/ из текста ссылки).

Общее правило: импорт через **«Импорт из буфера»**, **«Import from clipboard»** или сканирование QR. После импорта включить профиль и разрешить VPN-профиль в системе.

---

## Сводка: что установить

| Устройство | Рекомендуем | Запасной вариант |
|------------|-------------|------------------|
| **iPhone / iPad** | **Hiddify** | Streisand, V2Box, Shadowrocket |
| **Samsung / Android** | **Hiddify** | v2rayNG, NekoBox |
| **MacBook (macOS)** | **Hiddify** | V2Box, Nekoray |
| **Windows** | **Hiddify** | v2rayN, Nekoray |

---

## iPhone и iPad

Рекомендуемый порядок: сначала **Hiddify** (бесплатно), при проблемах — **Streisand** или платный **Shadowrocket**.

| Программа | Где скачать | Примечание |
|-----------|-------------|------------|
| **Hiddify** | [App Store — Hiddify Proxy & VPN](https://apps.apple.com/app/hiddify-proxy-vpn/id6596777532) | Лучший выбор для Reality + Vision |
| **Streisand** | [App Store — Streisand](https://apps.apple.com/app/streisand/id6450534064) | Лёгкий, хорошо с Reality |
| **V2Box** | [App Store — V2Box](https://apps.apple.com/app/v2box/id6446814690) | Стабильный, популярен |
| **Shadowrocket** | App Store (платно, ~$3) | Максимальная совместимость |

**Как подключить (Hiddify или Streisand на iPhone):**

1. Установить программу из App Store.
2. Скопировать на iPhone строку `vless://...` из файла `ИмяКлиента.txt` (AirDrop, Telegram «Избранное», почта).
3. Открыть приложение → **+** → **Import from clipboard** / **Импорт из буфера**.
4. Выбрать профиль → **Connect** / **Подключить**.
5. iOS запросит разрешение на VPN — **Allow** / **Разрешить**.
6. Если не подключается: в профиле проверить Reality и flow Vision (обычно подтягиваются из ссылки).

**Важно для iPhone:** Настройки → Основные → Дата и время → **автоматически**.

---

## Samsung и другие Android-телефоны

| Программа | Где скачать | Примечание |
|-----------|-------------|------------|
| **Hiddify** | [Google Play](https://play.google.com/store/apps/details?id=app.hiddify.com) или [GitHub releases](https://github.com/hiddify/hiddify-app/releases) | Рекомендуется для Samsung |
| **v2rayNG** | [Google Play](https://play.google.com/store/apps/details?id=com.v2ray.ang) или [GitHub](https://github.com/2dust/v2rayNG/releases) | Классика, много инструкций |
| **NekoBox** | [GitHub releases](https://github.com/MatsuriDayo/NekoBoxForAndroid/releases) | sing-box, установка APK вручную |

**Как подключить (Hiddify на Samsung):**

1. Установить **Hiddify** из Play Market или APK с GitHub.
2. Скопировать `vless://...` в буфер обмена.
3. Hiddify → **+** → **Add from clipboard** / **Добавить из буфера**.
4. Нажать **Connect**. Разрешить VPN.
5. При блокировке оператора: попробовать Wi‑Fi и мобильный интернет; включить режим **VPN** (TUN), не только прокси.

**Как подключить (v2rayNG на Samsung):**

1. Установить **v2rayNG**.
2. **+** → **Import config from Clipboard**.
3. Долгий тап по профилю → **Connect**.
4. Проверить: `flow` = `xtls-rprx-vision`, `security` = `reality`.

---

## MacBook (macOS)

| Программа | Где скачать | Примечание |
|-----------|-------------|------------|
| **Hiddify** | [GitHub releases — macOS](https://github.com/hiddify/hiddify-app/releases) | Рекомендуется |
| **V2Box** | [Mac App Store — V2Box](https://apps.apple.com/app/v2box/id6446814690) | Удобно из App Store |
| **Nekoray** | [GitHub — Nekoray](https://github.com/MatsuriDayo/nekoray/releases) | sing-box, гибкие правила |

**Как подключить (Hiddify на MacBook):**

1. Скачать `.dmg` или `.pkg` для macOS из последнего Release Hiddify.
2. Установить и запустить приложение.
3. Скопировать `vless://...` из `ИмяКлиента.txt`.
4. **Add profile from clipboard** / **Импорт из буфера** → **Connect**.
5. Для всего трафика: режим **TUN** или системный прокси.

---

## Windows (ПК и ноутбук)

| Программа | Где скачать | Примечание |
|-----------|-------------|------------|
| **Hiddify** | [GitHub releases — Windows](https://github.com/hiddify/hiddify-app/releases) | Рекомендуется, простой импорт |
| **v2rayN** | [GitHub — v2rayN](https://github.com/2dust/v2rayN/releases) | Привычен для VLESS/Reality |
| **Nekoray** | [GitHub — Nekoray](https://github.com/MatsuriDayo/nekoray/releases) | sing-box |

**Как подключить (Hiddify на Windows):**

1. Скачать установщик `.exe` из последнего Release Hiddify.
2. Установить (путь без кириллицы, например `C:\Tools\Hiddify\`).
3. Скопировать `vless://...` из `ИмяКлиента.txt`.
4. **Add profile from clipboard** → подключиться.
5. Режим **TUN** — для всего трафика; **System proxy** — только для приложений через прокси.

**Как подключить (v2rayN на Windows):**

1. Распаковать v2rayN в папку без кириллицы (например `C:\Tools\v2rayN\`).
2. Запустить `v2rayN.exe`.
3. **Серверы** → **Импортировать URL из буфера обмена**.
4. Enter по профилю → **Установить как активный сервер**.
5. Включить **TUN** или **Системный прокси** в нижней панели.

---

## Забрать конфиг с сервера

```bash
mkdir -p ~/projects/privateRealityVpn
scp USER@SERVER_IP:~/client-configs/ИмяКлиента.txt ~/projects/privateRealityVpn/
```

Одна ссылка = одно устройство. На второе — `./makeNewClient.sh ДругоеИмя` на сервере.

Не публикуйте `vless://` в открытых чатах: в ссылке UUID и параметры доступа.

---

## Если не подключается

1. Время на устройстве — автоматическое.
2. IP и порт в ссылке совпадают с `reality-server.env` на сервере.
3. На VPS: `sudo systemctl status xray` — active.
4. Firewall: открыт TCP 443 (или ваш порт).
5. Другая сеть (Wi‑Fi / мобильный интернет).
6. Обновить **Hiddify** / **v2rayNG** / **Streisand** до последней версии.
7. Пересоздать клиента на сервере: `./makeNewClient.sh НовоеИмя`.
