# Ссылки

[English](../en/LINKS.md) | **Русский**

> Загрузки, чаты, донат. Всё остальное живёт внутри этих доков —
> внешних гайдов больше нет.

## Загрузки ROM

- Начиная с 12.4 (27/11/2026) на Drive лежат **только полные zip без рута**.
  Ядерных вкусов с рутом там НЕТ.
- Вкусы с рутом (Blu Spark Next, WildKSU Baka, WildKSU Next) — двумя путями:
  - **OTA** — встроенный LeeGarUpdater предлагает их как обычные обновления;
  - **Вручную** — нарезки на [странице релизов GitHub](https://github.com/leegarchat/device_google_build/releases):
    скачайте ВСЕ `*.zip.part*` своего вкуса в одну папку и склейте
    (`cat *.zip.part* > rom.zip` на Linux/macOS,
    `copy /b *.zip.part* rom.zip` на Windows), затем сверьте sha256.
- Общая папка (все сборки): [Drive](https://drive.google.com/drive/folders/160d3KGHPnkksmYJ_ztDXOLXkXkl_jZj-)
- Pixel 8 (shiba): [Drive](https://drive.google.com/drive/u/0/folders/1rG6jMRvROnTLtYhW9chQGumz4N9EXS1d)
- Pixel 8 Pro (husky): [Drive](https://drive.google.com/drive/u/0/folders/1MbWiD6qDToeayp57L9kmYm_T3t6GtbFs)
- Pixel 8a (akita): [Drive](https://drive.google.com/drive/u/0/folders/1AvlY2_DihuRyUFKse1qi6EtZ3_WzuOj-)

<details>
<summary>Split ZIP — как склеить части с GitHub</summary>

> Скачай ВСЕ части СВОЕЙ сборки в отдельную папку. Не переименовывай
> (~4 ГБ свободно). Не мешай части разных сборок в одной папке.

**Android / Linux / macOS**

1. Открой терминал (Termux или терминал MT Manager на Android, Терминал
   на ПК) и перейди в папку с частями:
   `cd /sdcard/Download/<твоя-папка>`
   (Совет: в MT Manager терминал можно открыть прямо внутри папки).
2. Склей (замени `<твой-билд>` на точное имя файла со страницы релиза):
   `cat <твой-билд>.zip.part* > <твой-билд>.zip`
   Пример:
   `cat EvolutionX-17.0-20261205-shiba-12.5-Unofficial.zip.part* > EvolutionX-17.0-20261205-shiba-12.5-Unofficial.zip`
3. Проверь (должно совпасть с `.sha256sum` из релиза):
   `sha256sum <твой-билд>.zip`

**Windows (CMD)**

1. Положи все части СВОЕЙ сборки в одну папку, открой там CMD
   (или набери `cmd` в адресной строке проводника).
2. Склей (замени `<твой-билд>` на точное имя файла):
   `copy /b <твой-билд>.zip.part* <твой-билд>.zip`
   Пример:
   `copy /b EvolutionX-17.0-20261205-shiba-12.5-Unofficial.zip.part* EvolutionX-17.0-20261205-shiba-12.5-Unofficial.zip`
3. Проверь: `certutil -hashfile <твой-билд>.zip SHA256`

Хеш не сошёлся = битая часть. Перекачай её — не шей!

**Частые вопросы**

- Части в Download, а Termux их не видит? Сначала `termux-setup-storage` —
  файлы появятся в `~/storage/downloads` (или терминал MT Manager прямо
  внутри папки).
- Shiba / husky / akita? Качай вкус СВОЕГО устройства.
- Куда шить? Склеенный `rom.zip` — в OrangeFox (Install) или `adb sideload`.

</details>

## Стоковый boot (без рута)

- **6.1.162** — EvolutionX 12.3 начиная с 24.10.2026:
  - Pixel 8: [Drive](https://drive.google.com/drive/folders/1kEh7HaklCBUfBqVji3iOEIwl4PmBQngr?usp=drive_link)
  - Pixel 8 Pro: [Drive](https://drive.google.com/drive/folders/1JQ9dXeh4-_4hgnO52Iblysap49KGZoOh?usp=drive_link)
  - Pixel 8a: [Drive](https://drive.google.com/drive/folders/1kNmlngIuak_4efenfC8iasxU21MBN2cV?usp=drive_link)
- **6.1.157** — более старые EvolutionX 12.x:
  - Pixel 8: [Drive](https://drive.google.com/drive/folders/1_anleHdh9kraNcrpDnJXv1WyfWxiUYQw?usp=drive_link)
  - Pixel 8 Pro: [Drive](https://drive.google.com/drive/folders/1fcWUNDVoxFCkImUT9eIHynfDtl4W8qpH?usp=drive_link)
  - Pixel 8a: [Drive](https://drive.google.com/drive/folders/1FT6zbBcbrQGhL1-ZJsFgLBpDpUZsi700?usp=drive_link)

<details>
<summary>Drive пишет quota exceeded?</summary>

- Откройте общую папку, спуститесь по дереву к устройству / версии
  (например Husky → A17 → 2026.09.05 → file.zip).
- Правый клик (или три точки) → **Make a copy** — склонирует на ваш Drive.
- Качайте клон со своего Drive. Там квоты нет.

</details>

## Telegram

- Группа поддержки: [LeeGarChatEvox](https://t.me/LeeGarChatEvox)
- Канал: [@Pixel8Channel](https://t.me/Pixel8Channel)
- Группа: [@Pixel8Group](https://t.me/Pixel8Group)
- Новости OFox: [@OFRPforTensor](https://t.me/OFRPforTensor)
- Чат OFox Pixel 8 (zuma): [chat](https://t.me/OFRP_tensor_g3)
- Мейнтейнер: [@LeeGarGold](https://t.me/LeeGarGold) / [@LeeGarChat](https://t.me/LeeGarChat)

## Донат

- Boosty: [донат](https://boosty.to/leegar/donate)
- Telegram Tribute: [донат](https://t.me/tribute/app?startapp=ep_7qoBtdQOGgN4By7VFlvI65Mmc1EnWsOMLkbbgYXZSkqxCuqBNQ)
