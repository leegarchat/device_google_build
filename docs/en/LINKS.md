# Links

**English** | [Русский](../ru/LINKS.md)

> Downloads, chats, donate. Everything else lives inside these docs —
> no outside guides.

## ROM downloads

- Since 12.4 (27/11/2026) the Drive folders hold the **unrooted base**
  full zips only. Rooted kernel flavors are NOT on Drive.
- Rooted flavors (Blu Spark Next, WildKSU Baka, WildKSU Next) come two ways:
  - **OTA** — the built-in LeeGarUpdater offers them as regular updates;
  - **Manual** — split parts on the [GitHub releases page](https://github.com/leegarchat/device_google_build/releases):
    download ALL `*.zip.part*` of your flavor into one folder and join them
    (`cat *.zip.part* > rom.zip` on Linux/macOS,
    `copy /b *.zip.part* rom.zip` on Windows), then verify the sha256.
- Common folder (all builds): [Drive](https://drive.google.com/drive/folders/160d3KGHPnkksmYJ_ztDXOLXkXkl_jZj-)
- Pixel 8 (shiba): [Drive](https://drive.google.com/drive/u/0/folders/1rG6jMRvROnTLtYhW9chQGumz4N9EXS1d)
- Pixel 8 Pro (husky): [Drive](https://drive.google.com/drive/u/0/folders/1MbWiD6qDToeayp57L9kmYm_T3t6GtbFs)
- Pixel 8a (akita): [Drive](https://drive.google.com/drive/u/0/folders/1AvlY2_DihuRyUFKse1qi6EtZ3_WzuOj-)

<details>
<summary>Split ZIP — how to join parts from GitHub</summary>

> Download ALL parts of YOUR build into one separate folder. Do not rename
> them (~4 GB free space required). Never mix parts of different builds
> in one folder.

**Android / Linux / macOS**

1. Open a terminal (Termux or MT Manager terminal on Android, Terminal on
   PC) and go to the exact folder with the parts:
   `cd /sdcard/Download/<your-folder>`
   (Tip: in MT Manager you can open the terminal directly inside the folder).
2. Join (replace `<your-build>` with your exact filename from the release page):
   `cat <your-build>.zip.part* > <your-build>.zip`
   Example:
   `cat EvolutionX-17.0-20261205-shiba-12.5-Unofficial.zip.part* > EvolutionX-17.0-20261205-shiba-12.5-Unofficial.zip`
3. Verify (must match the `.sha256sum` from the release):
   `sha256sum <your-build>.zip`

**Windows (CMD)**

1. Put all parts of YOUR build into one separate folder, open CMD there
   (or type `cmd` in the Explorer address bar).
2. Join (replace `<your-build>` with your exact filename from the release page):
   `copy /b <your-build>.zip.part* <your-build>.zip`
   Example:
   `copy /b EvolutionX-17.0-20261205-shiba-12.5-Unofficial.zip.part* EvolutionX-17.0-20261205-shiba-12.5-Unofficial.zip`
3. Verify: `certutil -hashfile <your-build>.zip SHA256`

Hash mismatch = broken part. Re-download it — do NOT flash!

**FAQ**

- Parts are in Download but Termux can't see them? Run `termux-setup-storage`
  first — files appear in `~/storage/downloads` (or use MT Manager's
  terminal directly inside that folder).
- Shiba / husky / akita? Download the flavor of YOUR device.
- Where to flash? The joined `rom.zip` goes to OrangeFox (Install) or
  `adb sideload`.

</details>

## Stock boot (unroot)

- **6.1.162** — EvolutionX 12.3 from 24.10.2026:
  - Pixel 8: [Drive](https://drive.google.com/drive/folders/1kEh7HaklCBUfBqVji3iOEIwl4PmBQngr?usp=drive_link)
  - Pixel 8 Pro: [Drive](https://drive.google.com/drive/folders/1JQ9dXeh4-_4hgnO52Iblysap49KGZoOh?usp=drive_link)
  - Pixel 8a: [Drive](https://drive.google.com/drive/folders/1kNmlngIuak_4efenfC8iasxU21MBN2cV?usp=drive_link)
- **6.1.157** — older EvolutionX 12.x:
  - Pixel 8: [Drive](https://drive.google.com/drive/folders/1_anleHdh9kraNcrpDnJXv1WyfWxiUYQw?usp=drive_link)
  - Pixel 8 Pro: [Drive](https://drive.google.com/drive/folders/1fcWUNDVoxFCkImUT9eIHynfDtl4W8qpH?usp=drive_link)
  - Pixel 8a: [Drive](https://drive.google.com/drive/folders/1FT6zbBcbrQGhL1-ZJsFgLBpDpUZsi700?usp=drive_link)

<details>
<summary>Drive says quota exceeded?</summary>

- Open the shared folder, walk the tree to your device / version
  (e.g. Husky → A17 → 2026.09.05 → file.zip).
- Right-click (or three dots) → **Make a copy** — clones to your own Drive.
- Download the clone from your Drive. No quota there.

</details>

## Telegram

- Support group: [LeeGarChatEvox](https://t.me/LeeGarChatEvox)
- Channel: [@Pixel8Channel](https://t.me/Pixel8Channel)
- Group: [@Pixel8Group](https://t.me/Pixel8Group)
- OFox news: [@OFRPforTensor](https://t.me/OFRPforTensor)
- OFox Pixel 8 chat (zuma): [chat](https://t.me/OFRP_tensor_g3)
- Maintainer: [@LeeGarGold](https://t.me/LeeGarGold) / [@LeeGarChat](https://t.me/LeeGarChat)

## Donate

- Boosty: [donate](https://boosty.to/leegar/donate)
- Telegram Tribute: [donate](https://t.me/tribute/app?startapp=ep_7qoBtdQOGgN4By7VFlvI65Mmc1EnWsOMLkbbgYXZSkqxCuqBNQ)
