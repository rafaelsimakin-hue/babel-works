#!/usr/bin/env bash
# backup-rotate.sh — простые резервные копии папки/файла в tar.gz с ротацией.
# Использование: backup-rotate.sh <источник> [папка-назначение] [сколько-хранить]
# По умолчанию: назначение ~/backups, хранить 7 последних копий.
# Зависимости: только bash, tar, gzip, find, sort, head (есть в Linux/Arch/Omarchy).
set -euo pipefail

if [ "${1:-}" = "-h" ] || [ "${1:-}" = "--help" ] || [ -z "${1:-}" ]; then
  echo "Использование: $(basename "$0") <источник> [папка-назначение] [сколько-хранить]"
  echo "Пример: $(basename "$0") ~/Documents ~/backups 7"
  exit 0
fi

SRC="$1"
DST="${2:-$HOME/backups}"
KEEP="${3:-${KEEP:-7}}"
case "$KEEP" in ''|*[!0-9]*) echo "Ошибка: сколько-хранить должно быть числом" >&2; exit 2;; esac
[ "$KEEP" -ge 1 ] || { echo "Ошибка: хранить нужно хотя бы 1 копию" >&2; exit 2; }
[ -e "$SRC" ] || { echo "Ошибка: нет источника: $SRC" >&2; exit 1; }

SRC_ABS="$(cd "$(dirname "$SRC")" && pwd)/$(basename "$SRC")"
BASE="$(basename "$SRC_ABS")"
mkdir -p "$DST"
umask 077

STAMP="$(date +%Y%m%d-%H%M%S)"
OUT="$DST/${BASE}-${STAMP}.tar.gz"
tar -czf "$OUT" -C "$(dirname "$SRC_ABS")" "$BASE"
chmod 600 "$OUT" 2>/dev/null || true

# Ротация: оставляем только KEEP самых новых копий этого источника.
find "$DST" -maxdepth 1 -type f -name "${BASE}-*.tar.gz" -printf '%T@ %p\n' \
  | sort -nr | awk -v keep="$KEEP" 'NR > keep { sub(/^[^ ]+ /, ""); print }' \
  | while IFS= read -r old; do [ -n "$old" ] && rm -f -- "$old"; done

SIZE="$(wc -c < "$OUT" | tr -d ' ')"
echo "Готово: $OUT (${SIZE} байт, храню последних: $KEEP)"
