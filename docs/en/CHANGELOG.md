# Changelog

**English** | [Русский](https://github.com/leegarchat/device_google_build/blob/lineage-24.0-leegar-evox/docs/ru/CHANGELOG.md)

> One section per build, newest on top. A new build = new section here,
> old ones stay untouched.

## 12.5 — 06/12/2026

- **PEP addon: Flash Notify is off by default** — fixed the code-side
  default so a fresh install no longer blinks until you enable it
- **Base synced to the latest EvolutionX sources (uprev to 12.5)**
- **Themes avalanche**: ColorOS experience page (mobile icons, Dynamic
  Island, shade, volume parts), Liquid Glass page with live preview,
  volume panel styles with preview, new QS panel styles (One UI,
  Harmony, MyUI, ColorOS shade), new **shade layout setting**
  (split/combined) + shade blur switch, media seek-bar style picker
- **DynamicBar / Dynamic Island**: lyrics settings with translation
  language, Dynamic Island mode toggle, status glow and lock-screen
  switches, cards over the cutout
- **Lockscreen**: Blackhole screen-off animation, clock styles keyed by
  stable id
- **Weather (OmniJaws) reworked**: hourly/daily tabs, precipitation
  chance and amount, Open-Meteo geocoding search, failure reasons,
  provider fixes
- **Settings**: volume steps extended to ring and notifications,
  SIM PIN scramble layout, face-down detection toggle, clipboard
  auto-clear moved to Secure, navbar/QS and udfps fixes
- **SystemUI**: keep Now Playing above keyguard indications, online
  boot-animation catalog
- **Kernels**: same 4 flavors as 12.4 (Blu Spark Next, WildKSU Baka,
  WildKSU Next, Stock Non-root)
- **Full upstream list**: day-by-day EvoX source changes —
  [Evolution-X/changelog/cnb](https://github.com/Evolution-X/changelog/tree/cnb/changelogs)

## 12.4 — 27/11/2026

- **ROM**: synced with the latest sources
- **BakaSU**: auto-install script for the Manager removed
- **Stock images**: the GDrive base image now ships without root
- **OTA now comes in 4 kernel flavors** (kernel 6.1.162 everywhere):
  Blu Spark with KSU Next (tag `Blu Spark Next`), WildKSU with Baka /
  NEXT ksu (tags `WildKSU NEXT` and `WildKSU Baka`), and Stock Non-root

## 12.4 — 22/11/2026

- **BakaSU manager updated to 35262** ([download](https://nightly.link/Baka-SU/BakaSU/workflows/build-manager/main))
- **WildKSU kernel updated to r23** ([download](https://github.com/WildKernels/GKI_KernelSU_SUSFS/releases/tag/r23))
- **Base synced to the latest EvolutionX sources**
- **New built-in LeeGarUpdater** — split-archive downloads with per-part
  SHA-256, deep theme tuning via JSON, plus unsafe extras (flash the ROM
  via recovery, allow downgrade / ROM change)
- **OTA is back starting with this release**: hosting limits solved by
  splitting files on the GitHub release page, and the new Updater knows
  how to reassemble split archives
- **PEP: Addons hub fully redesigned** — new look and flow for the whole
  module manager
- **PEP: Xposed/LSPosed/Vector modules now work as plain APKs** — no
  manager app needed. You can still install Vector system-wide for full
  integration; it coexists fine with JAR addons, but for safe APK-module
  use turn on the force-Vector switch in PEP addons so dispatch isn't
  doubled
- **PEP addon: Flash Notify is off by default**
- **PEP: new biometric face addon** — restyled face-unlock prompt, plus
  tap the face icon to skip straight to fingerprint
- OrangeFox: Updatet to Beta 3 Patch 1

## 12.4 — 15/11/2026

- **OrangeFox**: Updated
- **ROM**: EvolutionX database updated to the latest version
- **ROM**: Android security updated to the November patch
- **PEP Addon**: Flash Notify - Hook update, many fine-tuning settings added for flashing lights for calls and notifications
- **BakaSU**: Manager moved to stable release. Not Dev.
- **BakaSU**: Fixed manager uninstallation during manual installation. The script is now more stable and responsive
- **PEP App**: Major Pixel Extra Parts update. Apps, redesign, hook fixes, framework fixes

## 12.3 — 31/10/2026

- **OrangeFox updated**: ver beta 2 patch 1
- **Base synced to the latest EvolutionX sources**
- **New PEP addon: Flash Notify** — custom camera-flash blink on
  notifications: flash count (1–50), total blink time and torch
  brightness, with a test button. Enabling it turns the system Camera
  flash toggle off by itself. Measured floor ~60ms per phase, so the
  total time always wins over the count.
- **Kernel WildKSU 22 + bakaSU manager** (resukisu renamed): the new
  built-in manager APK installs itself on first boot, pulls over all
  settings and themes from the old reSukiSU automatically, then removes
  it (two managers cannot coexist). Seamless if reSukiSU was installed
  before — nothing to do by hand.

## 12.3 — 24/10/2026

- **Stock blobs updated to CP3A.261005.005** (akita/husky/shiba):
  October vendor security patch and firmware from the stock images.
- **Kernel raised 6.1.157 → 6.1.162**, build matched to the October
  vendor blobs.
- **Face Unlock — the stock secure one**: hardware-backed (Class 3),
  works with banking apps. The third-party replacement is removed so
  it can't shadow the Pixel implementation.
- **OrangeFox updated**: new High-speed flash (ROM install in ~1 min
  instead of 4–5, optional toggle, sideload still uses the classic
  path), Live slot switch (flash ROM → GApps → Magisk in one go
  without rebooting recovery, fixed battery icon readings.
- Base synced to the latest EvolutionX sources.

## 12.3 — 20/10/2026

- **reSukiSU manager install fixed — works 100%**: the installer now runs
  in the KSU kernel context, so it starts on every boot with no SELinux
  denials. Fresh install, update from an older version, and keep-newer
  (no downgrade) all verified on-device. A deliberate user uninstall is
  still respected.
- **OrangeFox: Data formatting fixed** — works exactly as intended now and
  causes no follow-up issues.
- Base synced to the latest EvolutionX sources (Updater app rewrites and
  Face Unlock staying off included).
- **PEP: new RAM Purge addon** — a single button that drops all background
  activity (`kill-all`). Needs no root: PEP runs as system and already
  holds the permission. Measured on Pixel 8: free RAM 319 → 1700 MB,
  cold Maps start 2.8 → 1.3 s. Press it when the phone feels choked after
  a long uptime — not in a loop, one press is enough.
- **PEP: new Yandex Maps Fast addon** (for CIS users) — Vulkan render
  instead of the blocklisted OpenGL path (map tiles load ~10 s faster),
  discovery feed collapsed by default, taxi price button removed from
  place cards, search opens on the History tab. Only Vulkan is on by
  default; the rest are opt-in toggles.

## 12.3 — 15/10/2026

- Base synced to the latest EvolutionX source. October Android security patch.
  Vendor & boot security patches unchanged.
- Kernel: WildKSU release 20 → 21. Manager: reSukiSU RC1 → RC3.
- Recovery: OrangeFox updated to R12 — A16 source base.
- **reSukiSU manager auto-install** (KSU kernel builds only):
  the manager APK ships inside the system image as an inert file and is
  installed once as a regular user app after the first boot / first boot
  after update. A system setting remembers the handled version: same
  version → skip, newer on device → keep it (no downgrade), older or
  missing → install / update. Failed install retries next boot.
  A deliberate user uninstall is respected — no reinstall.
- **PEP: new LSPlant engine** (was Pine):
  - Own native backend instead of the old Pine binaries — faster and cleaner.
  - Hook engine starts in milliseconds instead of seconds.
  - Plays nice with other hook tools: if one is already injected, PEP uses it
    instead of injecting twice.
  - Old settings keep working — they are read automatically, new ones save
    in the new format.
  - Per-app blocks are respected: a blocked app stays unhooked after reboot.
  - Safe mode at injection: broken state disables hooks instead of crashing.
- **PEP: shade zoom reworked** (SystemUI hooks 2.2.22):
  - Zoom centered at 0: plus deepens shrink, minus reverses to enlarge.
  - Works even with blur at 0. No jump on entry, no flicker at edges.
  - Same smooth feel at 60 and 120 Hz.
  - Shade date opens Calendar again; AOD icon colors back.
- **PEP: addons update over the air** — all built-in modules rebuilt,
  version manifests + hosted files, update check inside the manager.
- **PEP: translations complete** — full string set in all languages.
- **PEP: patches refreshed** to the October source tree (part of the old
  patches upstream absorbed — retired).

## 12.2 — 27/09/2026

- Base synced to EvolutionX 12.2. September security patch.
- Kernel: WildKSU + ReSukisu (was KSU-Next).
- OrangeFox R12 recovery inside.
- SystemUI tweaks apply without restart (restart still recommended).
- Status-bar app icons: more stable, instant.
- Minor hook + PEP fixes.

## 12.1 — 05/09/2026

- Base synced to EvolutionX 12.1.
- **AutoLock (Media Sleep Guard)** — timer lock even during playback,
  wake-lock trigger mode, media auto-pause, 10 sec–60 min, live countdown.
- Now Playing fixed, fully working.

## 12.1 — 29/08/2026

- Base synced. August security patch (system + vendor + boot).
- **Auto-HBM rewritten** — stable, slider lock while active.
- **Silent theme install** — custom animations/shapes install with no taps,
  no Play Protect warnings.
- **DT2W reworked** — own SystemUI process, stable taps while locked.
- **Rotation animations** — built-ins + custom editor.
- **Launcher hooks** — stable Live-Tile removal, no more crashes.

## test — 20/08/2026 (shiba)

- Thermal engine built from source (was stock prebuilt) — bootloop fixed.
- Third-party app transition animations fixed.
- HBM sensor offsets fixed.
