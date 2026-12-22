#!/bin/zsh -f
set -eu
check=${0:A:h:h}/scripts/check-tsv.zsh
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
file=$tmp/отчёт.tsv
header=$'Файл\tПапка\tРезультат'
print -r -- "$header" > "$file"
zsh -f "$check" "$file" 3 0
printf '%s\t%s\t%s\n' .hidden.txt txt скопирован Заметка без-расширения скопирован >> "$file"
zsh -f "$check" "$file" 3 2
reject() {
  if zsh -f "$check" "$@" >"$tmp/log" 2>&1; then
    print -ru2 'Ожидался отказ при проверке TSV.'
    exit 1
  fi
}
reject "$file" 3 4
grep -Fq 'Строк данных 2, ожидалось 4.' "$tmp/log"
print -r -- '.hidden.txt\ttxt\tскопирован' >> "$file"
reject "$file" 3 3
grep -Fq 'Строка 4: полей 1, ожидалось 3.' "$tmp/log"
: > "$file"
reject "$file" 3 0
grep -Fq 'Отчёт пуст' "$tmp/log"
