#!/usr/bin/env bash
# ============================================================
# 1. Цветовые палитры и оформление TUI
# ============================================================
CLR_RESET="\033[0m"
CLR_BOLD="\033[1m"
CLR_DIM="\033[2m"
CLR_RED="\033[1;31m"
CLR_GREEN="\033[1;32m"
CLR_YELLOW="\033[1;33m"
CLR_BLUE="\033[1;34m"
CLR_MAGENTA="\033[1;35m"
CLR_CYAN="\033[1;36m"
CLR_WHITE="\033[1;37m"

safe_exit() {
    local code="${1:-1}"
    # Если скрипт вызван через source — ставим глобальный флаг и прерываем цикл
    # return на верхнем уровне (вне функции) корректно выходит из sourced-скрипта
    SAFE_EXIT_CODE="$code"
    SAFE_EXIT_REQUESTED=true
}

cleanup_on_interrupt() {
    echo -e "\n${CLR_RED}⚠️ Сборка прервана пользователем (SIGINT / Ctrl+C)${CLR_RESET}"
    if [ -n "$ACTIVE_BUILD_PID" ] && kill -0 "$ACTIVE_BUILD_PID" 2>/dev/null; then
        kill -TERM "$ACTIVE_BUILD_PID" 2>/dev/null || kill -KILL "$ACTIVE_BUILD_PID" 2>/dev/null
    fi
    pkill -P $$ 2>/dev/null || true
    trap - SIGINT SIGTERM
    if [[ "${BASH_SOURCE[0]}" != "${0}" ]]; then return 130; else exit 130; fi
}

trap cleanup_on_interrupt SIGINT SIGTERM

# ============================================================
# 2. Глобальные конфигурационные переменные по умолчанию
# ============================================================
DO_BUILD=false
APP_TARGET=""
VERSION_PART="cp2a"
FORCE_ENV=false
FORCE_LUNCH=false
JOBS="-j$(nproc 2>/dev/null || echo 8)"
KERNEL_DIR=""
BUILD_TYPE="userdebug"
DEVICE_CODE=""
DO_RELEASE=false
CUSTOM_RELEASE_PATH=""
DO_GH_RELEASE=false
BUILD_TAG=""
WITH_MANAGER=false
MODIFY_JSON=false
CLEAN_DEVICE=false
CLEAN_OUT=false
LS_KERNEL_FLAG=false
CUSTOM_LS_PATH=""

ACTIVE_BUILD_PID=""

# Roomservice (Lineage dependency fetcher) must never touch this tree:
# all repos are local, an auto `repo sync` on a failed product lookup
# would reset local device/vendor work. Dry-run = log only, no manifest
# writes, no sync.
export ROOMSERVICE_DRYRUN=true

SAFE_EXIT_REQUESTED=false
SAFE_EXIT_CODE=0

DEFAULT_KERNEL_BASE="device/google/pixel-kernels"
DEFAULT_RELEASE_BASE="device/google/release"

# ============================================================
# 3. Валидация и отображение ядер (--ls-kernel / -s)
# ============================================================
inspect_kernel_dir() {
    local kdir="$1"
    [ -d "$kdir" ] || return 1
    local name
    name=$(basename "$kdir")
    [[ "$name" == .* || "$name" == "anykernels" ]] && return 1

    local has_ko=false has_boot=false has_dtb=false has_dtbo=false has_image=false has_load=false
    local has_vendor_boot=false

    [ -n "$(find "$kdir" -maxdepth 3 -type f -name "*.ko" -print -quit 2>/dev/null)" ] && has_ko=true
    [ -f "$kdir/boot.img" ] && has_boot=true
    { [ -f "$kdir/dtb.img" ] || [ -n "$(find "$kdir" -maxdepth 3 -type f \( -name "*.dtb" -o -name "dtb" \) -print -quit 2>/dev/null)" ]; } && has_dtb=true
    [ -f "$kdir/dtbo.img" ] && has_dtbo=true
    [ -n "$(find "$kdir" -maxdepth 3 -type f \( -name "Image" -o -name "Image.gz" -o -name "Image.lz4" \) -print -quit 2>/dev/null)" ] && has_image=true
    [ -n "$(find "$kdir" -maxdepth 3 -type f \( -name "*.load" -o -name "*.blocklist" \) -print -quit 2>/dev/null)" ] && has_load=true

    # Строгая проверка: все базовые компоненты ядра должны присутствовать
    if [ "$has_ko" = true ] && [ "$has_boot" = true ] && [ "$has_dtb" = true ] && \
       [ "$has_dtbo" = true ] && [ "$has_image" = true ] && [ "$has_load" = true ]; then
        [ -f "$kdir/vendor_boot.img" ] && has_vendor_boot=true
        echo "$name|$has_vendor_boot"
        return 0
    fi
    return 1
}

list_kernels() {
    local target_path="${1:-$DEFAULT_KERNEL_BASE}"
    echo -e "${CLR_CYAN}╭──────────────────────────────────────────────────────────────────────────╮${CLR_RESET}"
    echo -e "${CLR_CYAN}│ 📦 Проверка и список доступных валидных ядер                            │${CLR_RESET}"
    echo -e "${CLR_CYAN}│ ${CLR_WHITE}Путь: $target_path${CLR_CYAN}${CLR_RESET}"
    echo -e "${CLR_CYAN}╰──────────────────────────────────────────────────────────────────────────╯${CLR_RESET}"

    if [ ! -d "$target_path" ]; then
        echo -e "${CLR_RED}❌ Ошибка: Директория '$target_path' не существует!${CLR_RESET}"
        return 1
    fi

    local valid_found=0
    printf "${CLR_MAGENTA}%-5s %-45s %-18s${CLR_RESET}\n" "№" "Имя директории ядра" "vendor_boot.img"
    echo -e "${CLR_DIM}──────────────────────────────────────────────────────────────────────────${CLR_RESET}"

    local idx=1
    for item in "$target_path"/*; do
        [ -d "$item" ] || continue
        local res
        res=$(inspect_kernel_dir "$item")
        if [ -n "$res" ]; then
            IFS='|' read -r kname vboot <<< "$res"
            local vboot_str="${CLR_DIM}-${CLR_RESET}"
            [ "$vboot" = "true" ] && vboot_str="${CLR_GREEN}✓ Есть${CLR_RESET}"
            printf "${CLR_CYAN}%-5d${CLR_RESET} ${CLR_WHITE}%-45s${CLR_RESET} %-18b\n" "$idx" "$kname" "$vboot_str"
            valid_found=$((idx++))
        fi
    done

    if [ $valid_found -eq 0 ]; then
        echo -e "${CLR_YELLOW}Готовые валидные директории ядер не найдены.${CLR_RESET}"
    fi
    echo ""
}

# ============================================================
# 4. Разбор аргументов командной строки
# ============================================================
show_help() {
    echo -e "${CLR_CYAN}${CLR_BOLD}Android ROM Build Engine (make.sh)${CLR_RESET}"
    echo -e "Использование: ${CLR_GREEN}source ./make.sh -b -d <device> [ОПЦИИ]${CLR_RESET}\n"
    echo -e "${CLR_YELLOW}Параметры компиляции:${CLR_RESET}"
    echo -e "  -b, --build             Запустить компиляцию целевого объекта."
    echo -e "  -d, --device <codename> Кодовое имя устройства (например: shiba, husky)."
    echo -e "  -a, --app <name>        Собрать конкретный модуль/приложение (например: Settings)."
    echo -e "  -v, --version <ver>     Версия платформы для lunch (по умолчанию: cp2a)."
    echo -e "  -t, --type <type>       Тип сборки: user, userdebug (по умолчанию), eng."
    echo -e "  -j, --jobs <num>        Количество параллельных потоков (например: -j16 или -j 16)."
    echo -e "  -k, --kernel <dir>      Кастомное ядро из device/google/pixel-kernels/."
    echo -e "  -s, --ls-kernel [path]  Вывести список валидных ядер."
    echo -e "  -e, --env               Принудительно перезапустить 'source build/envsetup.sh'."
    echo -e "  -l, --lunch             Принудительно перезапустить 'lunch'."
    echo -e "  -r, --release [path]    Экспортировать готовые артефакты в релизную папку."
    echo -e "  -R, --github-release  Залить сплиты в GitHub-релиз + обновить OTA JSON + архив в build/OTA/files/."
    echo -e "  -T, --tag <tag>       Тег сборки: response.tag в OTA JSON и суффикс тега GitHub-релиза."
    echo -e "  -M, --manager         Встроить SukiSU-менеджер (только для ksu-ядер, второй гейт)."
    echo -e "  -J, --json              Сформировать и модифицировать OTA JSON при релизе."
    echo -e "  -c, --clean-device      Удалить out/target/product/<device> перед сборкой."
    echo -e "  -C, --clean-out         Снести out/ целиком перед сборкой."
    echo -e "  -h, --help              Показать эту справку."
}

while [[ $# -gt 0 ]] && [ "$SAFE_EXIT_REQUESTED" = false ]; do
    case "$1" in
        -b|--build) DO_BUILD=true; shift ;;
        -a|--app)
            if [ -n "$2" ] && [[ "$2" != -* ]]; then
                APP_TARGET="$2"; shift 2
            else
                echo -e "${CLR_RED}❌ Ошибка: -a/--app требует имя целевого модуля${CLR_RESET}"; safe_exit 1
            fi
            ;;
        -v|--version)
            if [ -n "$2" ] && [[ "$2" != -* ]]; then
                VERSION_PART="$2"; shift 2
            else
                echo -e "${CLR_RED}❌ Ошибка: -v/--version требует параметр (например: cp2a)${CLR_RESET}"; safe_exit 1
            fi
            ;;
        -e|--env) FORCE_ENV=true; shift ;;
        -l|--lunch) FORCE_LUNCH=true; shift ;;
        -j|--jobs)
            if [ -n "$2" ] && [[ "$2" =~ ^[0-9]+$ ]]; then
                JOBS="-j$2"; shift 2
            else
                echo -e "${CLR_RED}❌ Ошибка: -j/--jobs требует числовой параметр${CLR_RESET}"; safe_exit 1
            fi
            ;;
        -j[0-9]*) JOBS="$1"; shift ;;
        -k|--kernel)
            if [ -n "$2" ] && [[ "$2" != -* ]]; then
                KERNEL_DIR="$2"; shift 2
            else
                echo -e "${CLR_RED}❌ Ошибка: -k/--kernel требует указания папки ядра${CLR_RESET}"; safe_exit 1
            fi
            ;;
        -s|--ls-kernel)
            LS_KERNEL_FLAG=true
            if [ -n "$2" ] && [[ "$2" != -* ]]; then
                CUSTOM_LS_PATH="$2"; shift 2
            else
                shift
            fi
            ;;
        -t|--type)
            if [ -n "$2" ] && [[ "$2" =~ ^(user|userdebug|eng)$ ]]; then
                BUILD_TYPE="$2"; shift 2
            else
                echo -e "${CLR_RED}❌ Ошибка: -t/--type принимает значения: user, userdebug, eng${CLR_RESET}"; safe_exit 1
            fi
            ;;
        -d|--device)
            if [ -n "$2" ] && [[ "$2" != -* ]]; then
                DEVICE_CODE="$2"; shift 2
            else
                echo -e "${CLR_RED}❌ Ошибка: -d/--device требует указания кодового имени устройства${CLR_RESET}"; safe_exit 1
            fi
            ;;
        -r|--release)
            DO_RELEASE=true
            if [ -n "$2" ] && [[ "$2" != -* ]]; then
                CUSTOM_RELEASE_PATH="$2"; shift 2
            else
                shift
            fi
            ;;
        -J|--json) MODIFY_JSON=true; shift ;;
        -R|--github-release) DO_GH_RELEASE=true; shift ;;
        -M|--manager) WITH_MANAGER=true; shift ;;
        -T|--tag)
            if [ -n "$2" ] && [[ "$2" != -* ]]; then
                BUILD_TAG="$2"; shift 2
            else
                echo -e "${CLR_RED}❌ Ошибка: -T/--tag требует значения${CLR_RESET}"; safe_exit 1
            fi
            ;;
        -c|--clean-device) CLEAN_DEVICE=true; shift ;;
        -C|--clean-out) CLEAN_OUT=true; shift ;;
        -h|--help) show_help; safe_exit 0 ;;
        *)
            echo -e "${CLR_RED}❌ Неизвестный параметр: $1${CLR_RESET}"
            show_help
            safe_exit 1
            ;;
    esac
done

# Если safe_exit был вызван из while-loop (например --help), выходим сразу
if [ "$SAFE_EXIT_REQUESTED" = true ]; then
    if [[ "${BASH_SOURCE[0]}" != "${0}" ]]; then
        return "$SAFE_EXIT_CODE"
    else
        exit "$SAFE_EXIT_CODE"
    fi
fi

if [ "$LS_KERNEL_FLAG" = true ]; then
    list_kernels "${CUSTOM_LS_PATH:-$DEFAULT_KERNEL_BASE}"
    if [[ "${BASH_SOURCE[0]}" != "${0}" ]]; then return 0; else exit 0; fi
fi

if [ "$DO_BUILD" = false ]; then
    echo -e "${CLR_YELLOW}Предупреждение: Флаг --build не передан. Используйте --help для справки.${CLR_RESET}"
    if [[ "${BASH_SOURCE[0]}" != "${0}" ]]; then return 0; else exit 0; fi
fi

if [ -z "$DEVICE_CODE" ]; then
    echo -e "${CLR_RED}❌ Ошибка: Не указано целевое устройство (--device / -d)!${CLR_RESET}"
    if [[ "${BASH_SOURCE[0]}" != "${0}" ]]; then return 1; else exit 1; fi
fi

# ============================================================
# 5. Инициализация окружения (envsetup & lunch)
# ============================================================
if [ -n "$KERNEL_DIR" ]; then
    export TARGET_KERNEL_DIR_EXT="$KERNEL_DIR"
    echo -e "${CLR_GREEN}✓ Установлено кастомное ядро:${CLR_RESET} $KERNEL_DIR"
fi

PRIMARY_LUNCH="lineage_${DEVICE_CODE}-${VERSION_PART}-${BUILD_TYPE}"
FALLBACK_LUNCH_1="evolution_${DEVICE_CODE}-${VERSION_PART}-${BUILD_TYPE}"
FALLBACK_LUNCH_2="evolution_${DEVICE_CODE}-${BUILD_TYPE}"

if [ "$FORCE_ENV" = true ] || ! type -t m >/dev/null 2>&1; then
    echo -e "${CLR_YELLOW}--> source build/envsetup.sh${CLR_RESET}"
    if [ -f "build/envsetup.sh" ]; then
        source build/envsetup.sh
    else
        echo -e "${CLR_RED}❌ Файл build/envsetup.sh не найден!${CLR_RESET}"
        if [[ "${BASH_SOURCE[0]}" != "${0}" ]]; then return 1; else exit 1; fi
    fi
fi

if [ "$FORCE_LUNCH" = true ] || [[ "${TARGET_PRODUCT:-}" != *"$DEVICE_CODE"* ]] || [[ "${TARGET_BUILD_VARIANT:-}" != "$BUILD_TYPE" ]]; then
    echo -e "${CLR_YELLOW}--> Подготовка конфигурации (lunch $PRIMARY_LUNCH)...${CLR_RESET}"
    if ! lunch "$PRIMARY_LUNCH" 2>/dev/null; then
        echo -e "${CLR_YELLOW}    lineage_ не найден, пробуем evolution_...${CLR_RESET}"
        if ! lunch "$FALLBACK_LUNCH_1" 2>/dev/null; then
            echo -e "${CLR_YELLOW}    evolution_-version не найден, пробуем evolution_ без версии...${CLR_RESET}"
            lunch "$FALLBACK_LUNCH_2"
        fi
    fi
    # Fail fast: a lineage lunch without LINEAGE_BUILD means board config
    # (incl. lineageVarsPlugin) is silently skipped and the build dies much
    # later in Soong with "unknown variable". Never continue in that state.
    if [[ "$PRIMARY_LUNCH" == lineage_* && -z "${LINEAGE_BUILD:-}" ]]; then
        echo -e "${CLR_RED}❌ Lunch не выставил LINEAGE_BUILD (TARGET_PRODUCT=${TARGET_PRODUCT:-<empty>}).${CLR_RESET}"
        echo -e "${CLR_RED}   Прерываю до сборки: иначе Soong упадёт с 'unknown variable'. Проверь наличие продукта и перезапусти с -l.${CLR_RESET}"
        if [[ "${BASH_SOURCE[0]}" != "${0}" ]]; then return 1; else exit 1; fi
    fi
fi

# ============================================================
# 6. Запуск процесса компиляции и вывода TUI
# ============================================================
TARGET_CMD="${APP_TARGET:-evolution}"
CMD_LABEL="$TARGET_CMD ($JOBS)"

if [ "$CLEAN_OUT" = true ]; then
    echo -e "${CLR_YELLOW}⚠ Снос out/ целиком перед сборкой...${CLR_RESET}"
    rm -rf out
elif [ "$CLEAN_DEVICE" = true ]; then
    echo -e "${CLR_YELLOW}⚠ Удаление out/target/product/$DEVICE_CODE перед сборкой...${CLR_RESET}"
    rm -rf "out/target/product/$DEVICE_CODE"
fi

echo -e "${CLR_CYAN}╭──────────────────────────────────────────────────────────────────────────╮${CLR_RESET}"
printf "${CLR_CYAN}│ ${CLR_GREEN}Запуск сборки:${CLR_RESET} ${CLR_WHITE}%-54s${CLR_RESET} ${CLR_CYAN}│${CLR_RESET}\n" "$CMD_LABEL"
echo -e "${CLR_CYAN}╰──────────────────────────────────────────────────────────────────────────╯${CLR_RESET}"

BUILD_START_TIME=$(date +%s)

# Запускаем компиляцию с парсингом прогресса Ninja на лету
# Второй гейт SukiSU-менеджера (первый — ksu в имени каталога ядра,
# см. device/google/zuma/sukisu/sukisu.mk): виден make как env-переменная.
if [ "$WITH_MANAGER" = true ]; then
    export WITH_SUKISU_MANAGER=true
    echo -e "${CLR_GREEN}--> SukiSU manager: ВКЛ (WITH_SUKISU_MANAGER=true)${CLR_RESET}"
fi
# m nothing -j4 && m "$TARGET_CMD" $JOBS
m "$TARGET_CMD" $JOBS

BUILD_EXIT_CODE=$?
BUILD_END_TIME=$(date +%s)
BUILD_DURATION=$((BUILD_END_TIME - BUILD_START_TIME))

echo -e "\n"
if [ $BUILD_EXIT_CODE -ne 0 ]; then
    echo -e "${CLR_RED}❌ Сборка завершилась с ошибкой! (код $BUILD_EXIT_CODE, длительность ${BUILD_DURATION}с)${CLR_RESET}"
    if [[ "${BASH_SOURCE[0]}" != "${0}" ]]; then return "$BUILD_EXIT_CODE"; else exit "$BUILD_EXIT_CODE"; fi
fi

echo -e "${CLR_GREEN}✨ Сборка успешно завершена за ${BUILD_DURATION} сек!${CLR_RESET}"

# Touch ключевых img текущим временем — свежие файлы видно сразу.
# Выполняется ВСЕГДА после успешной сборки (раньше было только внутри
# --release, поэтому без -r даты не обновлялись). Ключ -c: не создавать
# пустые файлы, если какого-то образа нет.
touch -c "out/target/product/$DEVICE_CODE"/boot.img \
    "out/target/product/$DEVICE_CODE"/dtbo.img \
    "out/target/product/$DEVICE_CODE"/init_boot.img \
    "out/target/product/$DEVICE_CODE"/vendor_boot.img \
    "out/target/product/$DEVICE_CODE"/vendor_kernel_boot.img \
    "out/target/product/$DEVICE_CODE"/vbmeta.img \
    "out/target/product/$DEVICE_CODE"/vbmeta_system.img \
    "out/target/product/$DEVICE_CODE"/vbmeta_vendor.img 2>/dev/null || true

# ============================================================
# 7. Экспорт релиза (--release / --json)
# ============================================================
if [ "$DO_RELEASE" = true ]; then
    SRC_DIR="out/target/product/$DEVICE_CODE"
    DATE_STR=$(date +%Y%m%d)
    KERNEL_SUFFIX="${TARGET_KERNEL_DIR_EXT:-StockKernel}"

    if [ -n "$CUSTOM_RELEASE_PATH" ]; then
        RELEASE_DIR="$CUSTOM_RELEASE_PATH"
    else
        RELEASE_DIR="$DEFAULT_RELEASE_BASE/$DATE_STR/$DEVICE_CODE/$KERNEL_SUFFIX"
    fi

    echo -e "${CLR_CYAN}=== RELEASE: Экспорт артефактов в $RELEASE_DIR ===${CLR_RESET}"
    mkdir -p "$RELEASE_DIR"

    ZIP_PATH=$(ls -t "$SRC_DIR"/*.zip 2>/dev/null | head -n 1)
    if [ -z "$ZIP_PATH" ]; then
        echo -e "${CLR_RED}❌ Ошибка: Готовый ZIP-архив не найден в $SRC_DIR!${CLR_RESET}"
        if [[ "${BASH_SOURCE[0]}" != "${0}" ]]; then return 1; else exit 1; fi
    fi

    ZIP_NAME=$(basename "$ZIP_PATH")
    echo -e "  ${CLR_GREEN}Копирование ZIP:${CLR_RESET} $ZIP_NAME"
    cp "$ZIP_PATH" "$RELEASE_DIR/"

    IMAGES=("dtbo.img" "vendor_boot.img" "vendor_kernel_boot.img" "boot.img" "init_boot.img")
    for img in "${IMAGES[@]}"; do
        if [ -f "$SRC_DIR/$img" ]; then
            echo -e "  ${CLR_GREEN}Копирование:${CLR_RESET} $img"
            cp "$SRC_DIR/$img" "$RELEASE_DIR/"
        fi
    done

    for vb in "$SRC_DIR"/vbmeta*.img; do
        [ -f "$vb" ] || continue
        echo -e "  ${CLR_GREEN}Копирование:${CLR_RESET} $(basename "$vb")"
        cp "$vb" "$RELEASE_DIR/"
    done

    # Модификация OTA JSON
    if [ "$MODIFY_JSON" = true ]; then
        JSON_SRC="$SRC_DIR/${DEVICE_CODE}.json"
        if [ -f "$JSON_SRC" ]; then
            JSON_DST="$RELEASE_DIR/${ZIP_NAME%.zip}.json"
            echo -e "  ${CLR_GREEN}Модификация OTA JSON...${CLR_RESET}"
            python3 - "$JSON_SRC" "$JSON_DST" <<'PYEOF'
import json, sys
from datetime import datetime

src, dst = sys.argv[1], sys.argv[2]
with open(src, 'r', encoding='utf-8') as f:
    data = json.load(f)

resp = data['response'][0]
resp['maintainer']           = 'LeeGarChat'
resp['oem']                  = 'Google'
resp['buildtype']            = 'user'
resp['forum']                = 'https://t.me/EvoX_LeeGarChat'
resp['paypal']               = 'https://boosty.to/leegar/'
resp['github']               = 'leegarchat'
resp['currently_maintained'] = True

ts = resp.get('timestamp', 0)
try:
    dt = datetime.fromtimestamp(int(ts))
    human = dt.strftime('%Y-%m-%d %H:%M:%S')
    new_resp = {}
    for k, v in resp.items():
        new_resp[k] = v
        if k == 'timestamp':
            new_resp['_timestamp_readable']    = human + ' (локальный часовой пояс)'
            new_resp['_timestamp_convert_cmd'] = "date -d '" + human + "' +%s"
            new_resp['_timestamp_note']        = 'Редактируйте _timestamp_readable, затем запустите _timestamp_convert_cmd'
    data['response'][0] = new_resp
except Exception:
    pass

with open(dst, 'w', encoding='utf-8') as f:
    json.dump(data, f, indent=2, ensure_ascii=False)
print('OK')
PYEOF
            echo -e "  ${CLR_GREEN}✓ OTA JSON сохранен:${CLR_RESET} $(basename "$JSON_DST")"
        fi
    fi

    echo -e "${CLR_GREEN}✓ Релиз сформирован успешно!${CLR_RESET}\n"

    # Touch копий в релизной папке (исходники в out/ уже потроганы выше).
    touch -c "$RELEASE_DIR"/boot.img \
        "$RELEASE_DIR"/dtbo.img \
        "$RELEASE_DIR"/init_boot.img \
        "$RELEASE_DIR"/vendor_boot.img \
        "$RELEASE_DIR"/vendor_kernel_boot.img \
        "$RELEASE_DIR"/vbmeta.img \
        "$RELEASE_DIR"/vbmeta_system.img \
        "$RELEASE_DIR"/vbmeta_vendor.img 2>/dev/null || true
fi

# ============================================================
# 8. Пост-обработка: сплит ZIP + LeeGarUpdater JSON (всегда)
# ============================================================
# - Режет итоговый ZIP на части лимитом 1.2 GiB прямо в
#   out/target/product/<device>/ (rom.zip.part00, .part01, ...).
# - Дополняет out/.../<device>.json под LeeGarUpdater: id (если нет),
#   os_sdk_level / os_patch_level из build.prop (если нет),
#   parts [{name, url, size, sha256}] (url пустые — вставить вручную).
#   Никаких ссылок: только инфо по рому (версия, API, патч) + хэши.
#   Отдельных флагов не требует.
OUT_DEV_DIR="out/target/product/$DEVICE_CODE"
ZIP_FOR_SPLIT=$(ls -t "$OUT_DEV_DIR"/*.zip 2>/dev/null | head -n 1)
if [ -z "$ZIP_FOR_SPLIT" ]; then
    echo -e "${CLR_DIM}-- Пост-обработка пропущена: ZIP не найден (вероятно, сборка модуля через -a).${CLR_RESET}"
else
    SPLIT_LIMIT=1288490188  # 1.2 GiB в байтах
    SPLIT_PREFIX="${ZIP_FOR_SPLIT}.part"
    ZIP_SIZE=$(stat -c%s "$ZIP_FOR_SPLIT")

    echo -e "${CLR_CYAN}=== SPLIT: нарезка $(basename "$ZIP_FOR_SPLIT") (лимит 1.2 GiB) ===${CLR_RESET}"
    rm -f "${SPLIT_PREFIX}"*
    PARTS_MANIFEST=$(mktemp)

    if [ "$ZIP_SIZE" -gt "$SPLIT_LIMIT" ]; then
        split -b "$SPLIT_LIMIT" -d "$ZIP_FOR_SPLIT" "$SPLIT_PREFIX"
        for part in "${SPLIT_PREFIX}"*; do
            [ -f "$part" ] || continue
            echo "$(basename "$part")|$(stat -c%s "$part")|$(sha256sum "$part" | cut -d' ' -f1)" >> "$PARTS_MANIFEST"
        done
        echo -e "  ${CLR_GREEN}Частей:${CLR_RESET} $(wc -l < "$PARTS_MANIFEST")"
    else
        echo -e "  ${CLR_DIM}Файл меньше лимита — нарезка не требуется.${CLR_RESET}"
    fi

    # os_sdk_level / os_patch_level из собранного build.prop
    OS_SDK_LEVEL=""
    OS_PATCH_LEVEL=""
    for bp in "$OUT_DEV_DIR/system/build.prop" "$OUT_DEV_DIR/system_ext/build.prop" "$OUT_DEV_DIR/vendor/build.prop"; do
        [ -f "$bp" ] || continue
        [ -z "$OS_SDK_LEVEL" ] && OS_SDK_LEVEL=$(grep -m1 '^ro.build.version.sdk=' "$bp" 2>/dev/null | cut -d= -f2)
        [ -z "$OS_PATCH_LEVEL" ] && OS_PATCH_LEVEL=$(grep -m1 '^ro.build.version.security_patch=' "$bp" 2>/dev/null | cut -d= -f2)
    done

    JSON_OUT="$OUT_DEV_DIR/${DEVICE_CODE}.json"
    if [ -f "$JSON_OUT" ]; then
        echo -e "  ${CLR_GREEN}Дополнение Updater JSON:${CLR_RESET} $(basename "$JSON_OUT")"
        python3 - "$JSON_OUT" "$PARTS_MANIFEST" "$OS_SDK_LEVEL" "$OS_PATCH_LEVEL" <<'PYEOF'
import json, sys

dst, manifest, os_sdk, os_patch = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]
with open(dst, 'r', encoding='utf-8') as f:
    data = json.load(f)

resp = data['response'][0]

# id по имени файла, если отсутствует (фолбэк апдейтера: id -> sha256 -> filename_timestamp)
if not resp.get('id'):
    fn = resp.get('filename', '')
    resp['id'] = fn[:-4] if fn.endswith('.zip') else fn

# Инфо по рому из build.prop (не перезаписывать уже заполненное)
if os_sdk.isdigit() and not resp.get('os_sdk_level'):
    resp['os_sdk_level'] = int(os_sdk)
if os_patch and not resp.get('os_patch_level'):
    resp['os_patch_level'] = os_patch

parts = []
try:
    with open(manifest, 'r', encoding='utf-8') as f:
        for line in f:
            line = line.strip()
            if not line:
                continue
            name, size, sha256 = line.split('|')
            parts.append({
                'name': name,
                'url': '',  # <-- вставить вручную
                'size': int(size),
                'sha256': sha256,
            })
except FileNotFoundError:
    pass

resp['parts'] = parts

with open(dst, 'w', encoding='utf-8') as f:
    json.dump(data, f, indent=2, ensure_ascii=False)
print('OK, parts:', len(parts))
PYEOF
        echo -e "  ${CLR_GREEN}✓ Updater JSON дополнен (id, os, parts)${CLR_RESET}"
    else
        echo -e "${CLR_YELLOW}⚠ Updater JSON не найден ($JSON_OUT), пропуск.${CLR_RESET}"
    fi
    rm -f "$PARTS_MANIFEST"
fi

# ============================================================
# 9. GitHub-релиз (-R): пуш сплитов + OTA/{device}.json + архив
# ============================================================
# - Тег релиза: {ИМЯ_ФАЙЛА_БЕЗ_ZIP}-{HHMMSS}-{TAG}, где TAG из -T/--tag
#   (без -T наследуется текущий response[0].tag из OTA JSON).
# - Заливает сплит-части (*.part*) + sha256sum в leegarchat/device_google_build.
# - Клонирует response[0], обновляет поля/ссылки, вставляет новым [0].
# - Копирует сплиты + 8 img + full.zip + response.json
#   в build/OTA/files/{device}/{ТЕГ_РЕЛИЗА}/.
# - Ключ: device/google/build/OTA/github_key.json (в gitignore).
if [ "$DO_GH_RELEASE" = true ]; then
    SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    REPO_ROOT="$(cd "$SCRIPT_DIR/../../../.." && pwd)"
    OTA_JSON="$REPO_ROOT/device/google/build/OTA/${DEVICE_CODE}.json"
    OUT_DEV_DIR="out/target/product/$DEVICE_CODE"
    ZIP_FOR_SPLIT=$(ls -t "$OUT_DEV_DIR"/*.zip 2>/dev/null | grep -v '\.part' | head -n 1)
    if [ -z "$ZIP_FOR_SPLIT" ]; then
        echo -e "${CLR_RED}❌ Ошибка: Готовый ZIP не найден в $OUT_DEV_DIR!${CLR_RESET}"
        if [[ "${BASH_SOURCE[0]}" != "${0}" ]]; then return 1; else exit 1; fi
    fi
    ZIP_NAME=$(basename "$ZIP_FOR_SPLIT")
    ZIP_BASE="${ZIP_NAME%.zip}"
    TIME_HMS=$(date +%H%M%S)
    GH_KEY_FILE="$REPO_ROOT/device/google/build/OTA/github_key.json"
    GH_REPO="leegarchat/device_google_build"

    echo -e "${CLR_CYAN}=== GITHUB-RELEASE: $ZIP_BASE ===${CLR_RESET}"
    GH_OUT=$(python3 - "$OTA_JSON" "$ZIP_FOR_SPLIT" "$TIME_HMS" "$GH_KEY_FILE" "$GH_REPO" "$BUILD_TAG" <<'PYEOF'
import hashlib, json, os, sys, urllib.request, urllib.error

ota_json, zip_path, time_hms, key_file, repo, cli_tag = sys.argv[1:7]
api = 'https://api.github.com'
uploads = 'https://uploads.github.com'

def die(msg):
    print('FATAL: ' + msg, file=sys.stderr)
    sys.exit(1)

# --- ключ ---
try:
    with open(key_file, 'r', encoding='utf-8') as f:
        key_data = json.load(f)
    token = key_data.get('key', '')
except Exception as e:
    die('не читается %s: %s' % (key_file, e))
if not token:
    die('пустой key в %s' % key_file)
if key_data.get('to_date'):
    print('NOTE: to_date=%s (проверь срок действия токена)' % key_data['to_date'])

def req(method, url, data=None, ctype='application/json'):
    r = urllib.request.Request(url, method=method,
        headers={'Authorization': 'Bearer ' + token,
                 'Accept': 'application/vnd.github+json',
                 'X-GitHub-Api-Version': '2022-11-28',
                 'Content-Type': ctype})
    try:
        with urllib.request.urlopen(r, data=data) as resp:
            return resp.status, json.loads(resp.read().decode('utf-8'))
    except urllib.error.HTTPError as e:
        try:
            body = json.loads(e.read().decode('utf-8'))
        except Exception:
            body = {}
        return e.code, body

# --- OTA JSON: шаблон = response[0] ---
try:
    with open(ota_json, 'r', encoding='utf-8') as f:
        odata = json.load(f)
except Exception as e:
    die('не читается %s: %s' % (ota_json, e))
resp_list = odata.get('response', [])
if not resp_list:
    die('пустой response в %s' % ota_json)
tpl = dict(resp_list[0])
tagval = cli_tag if cli_tag else tpl.get('tag', 'GApps')
# GitHub-тег без пробелов, в OTA JSON tag пишется как есть
gh_tag = tagval.replace(' ', '_')
teg_rel = '%s-%s-%s' % (os.path.basename(zip_path)[:-4], time_hms, gh_tag)

# --- ассеты: сплиты + sha256sum рядом ---
def file_hashes(p, algos=('md5', 'sha256')):
    h = {a: hashlib.new(a) for a in algos}
    with open(p, 'rb') as f:
        for chunk in iter(lambda: f.read(128 * 1024 * 1024), b''):
            for x in h.values():
                x.update(chunk)
    return {a: x.hexdigest() for a, x in h.items()}

d = os.path.dirname(zip_path)
base = os.path.basename(zip_path)
assets = sorted([os.path.join(d, f) for f in os.listdir(d)
                 if f.startswith(base + '.part')]) if os.path.isdir(d) else []
for extra in (zip_path + '.sha256sum',):
    if os.path.isfile(extra):
        assets.append(extra)
if not assets:
    # целый zip, если нарезки не было
    assets = [zip_path]
part_names = [os.path.basename(a) for a in assets if '.part' in os.path.basename(a)]
fh = file_hashes(zip_path)
part_sums = {}
for a in assets:
    if '.part' in os.path.basename(a):
        part_sums[os.path.basename(a)] = (
            os.path.getsize(a), file_hashes(a, ('sha256',))['sha256'])

# --- тело релиза: короткая инструкция по склейке + чексуммы ---
_win_copy = '+'.join(part_names) if part_names else base
_body = []
_body.append('### Split ZIP: download ALL *.part* files, join in numeric order')
_body.append('  Linux/macOS: `cat *.zip.part* > %s`' % base)
_body.append('  Windows CMD: `copy /b %s %s`' % (_win_copy, base))
_body.append('Verify: `sha256sum %s` must match the full sha256 below.' % base)
_body.append('')
_body.append('### Сборка сплита: скачайте ВСЕ части в одну папку, склейте по порядку')
_body.append('  Linux/macOS: `cat *.zip.part* > %s`' % base)
_body.append('  Windows: `copy /b %s %s`' % (_win_copy, base))
_body.append('Проверьте sha256 склеенного файла. Не сошёлся — перекачайте часть, не шейте.')
_body.append('')
_body.append('### SHA256SUMS')
_body.append('%s  %s' % (fh['sha256'], base))
for pn in part_names:
    _sz, _sh = part_sums[pn]
    _body.append('%s  %s' % (_sh, pn))
_body.append('')
_body.append('Changelog: %s' % tpl.get('changelog_url', ''))
BODY = '\n'.join(_body)

# --- релиз: найти по тегу или создать ---
status, rel = req('GET', '%s/repos/%s/releases/tags/%s' % (api, repo, teg_rel))
if status == 200:
    print('NOTE: релиз %s уже существует, доливаю ассеты в него' % teg_rel)
    rel_id, up_url = rel['id'], rel['upload_url'].split('{')[0]
elif status == 404:
    status, rel = req('POST', '%s/repos/%s/releases' % (api, repo),
        json.dumps({'tag_name': teg_rel, 'name': teg_rel,
            'body': BODY, 'draft': False, 'prerelease': True}).encode('utf-8'))
    if status != 201:
        die('не создался релиз: %s %s' % (status, rel))
    rel_id, up_url = rel['id'], rel['upload_url'].split('{')[0]
    print('OK: создан релиз %s (id %s)' % (teg_rel, rel_id))
else:
    die('GitHub API: %s %s' % (status, rel))

# --- заливка ассетов (хеши уже посчитаны выше) ---
for a in assets:
    aname = os.path.basename(a)
    with open(a, 'rb') as f:
        blob = f.read()
    st, out = req('POST', '%s?name=%s' % (up_url, aname), blob,
                  'application/octet-stream')
    if st not in (200, 201):
        print('WARN: %s -> %s %s' % (aname, st, out.get('message', out)))
        die('заливка %s не удалась' % aname)
    print('OK: залит %s (%d Б)' % (aname, len(blob)))

# --- новый response[0] ---
new = dict(tpl)
new['id'] = os.path.basename(zip_path)[:-4]
new['filename'] = base
import time as _t
new['timestamp'] = int(_t.time())
new['md5'] = fh['md5']
new['sha256'] = fh['sha256']
new['size'] = os.path.getsize(zip_path)
new['tag'] = tagval
parts = []
for a in assets:
    if '.part' not in os.path.basename(a):
        continue
    aname = os.path.basename(a)
    _sz, _sh = part_sums[aname]
    parts.append({'name': aname,
        'url': 'https://github.com/%s/releases/download/%s/%s' % (
            repo, teg_rel, aname),
        'size': _sz, 'sha256': _sh})
new['parts'] = parts
if parts:
    new['download'] = parts[0]['url']
else:
    new['download'] = 'https://github.com/%s/releases/download/%s/%s' % (
        repo, teg_rel, base)
odata['response'] = [new] + resp_list
with open(ota_json, 'w', encoding='utf-8') as f:
    json.dump(odata, f, indent=2, ensure_ascii=False)
print('OK: %s обновлён, новый [0] id=%s' % (ota_json, new['id']))

# --- наружу: переменные для bash (значения в кавычках JSON — тег может содержать пробелы) ---
print('TEG_REL=%s' % json.dumps(teg_rel))
print('TAGVAL=%s' % json.dumps(tagval))
PYEOF
)
    PY_RC=$?
    echo "$GH_OUT" | grep -vE '^(TEG_REL|TAGVAL)=' || true
    if [ "$PY_RC" -ne 0 ]; then
        echo -e "${CLR_RED}❌ GitHub-релиз не удался.${CLR_RESET}"
        if [[ "${BASH_SOURCE[0]}" != "${0}" ]]; then return 1; else exit 1; fi
    fi
    eval "$(echo "$GH_OUT" | grep -E '^(TEG_REL|TAGVAL)=')"
    if [ -z "$TEG_REL" ]; then
        echo -e "${CLR_RED}❌ Не получен тег релиза.${CLR_RESET}"
        if [[ "${BASH_SOURCE[0]}" != "${0}" ]]; then return 1; else exit 1; fi
    fi

    # --- архивная копия: сплиты + 8 img + full.zip + response.json ---
    FILES_DST="device/google/build/OTA/files/$DEVICE_CODE/$TEG_REL"
    mkdir -p "$FILES_DST"
    for part in "${ZIP_FOR_SPLIT}".part*; do
        [ -f "$part" ] && cp "$part" "$FILES_DST/"
    done
    for img in boot.img dtbo.img init_boot.img vendor_boot.img vendor_kernel_boot.img vbmeta.img vbmeta_system.img vbmeta_vendor.img; do
        [ -f "$OUT_DEV_DIR/$img" ] && cp "$OUT_DEV_DIR/$img" "$FILES_DST/"
    done
    cp "$ZIP_FOR_SPLIT" "$FILES_DST/"
    python3 - "$OTA_JSON" "$FILES_DST/response.json" <<'PYEOF'
import json, sys
src, dst = sys.argv[1], sys.argv[2]
with open(src, 'r', encoding='utf-8') as f:
    data = json.load(f)
with open(dst, 'w', encoding='utf-8') as f:
    json.dump(data['response'][0], f, indent=2, ensure_ascii=False)
print('OK: response.json сохранён')
PYEOF
    echo -e "${CLR_GREEN}✓ Архивная копия: $FILES_DST ($(ls "$FILES_DST" | wc -l) файлов)${CLR_RESET}"
    echo -e "${CLR_GREEN}✓ GitHub-релиз $TEG_REL готов!${CLR_RESET}\n"
fi

# Корректный выход: return для source, exit для прямого запуска
if [[ "${BASH_SOURCE[0]}" != "${0}" ]]; then
    return 0
else
    exit 0
fi