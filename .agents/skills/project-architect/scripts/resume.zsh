#!/bin/zsh -f
# Восстановление только стандартных файлов по согласованному ТЗ.
set -eu
here=${0:A:h}
assets=$here:h/assets
tmp=''
snapshot=''
cleanup() {
  if [[ -n $tmp ]]; then unlink "$tmp"; fi
  if [[ -n $snapshot ]]; then unlink "$snapshot"; fi
}
trap cleanup EXIT
trap 'exit 143' TERM
trap 'exit 130' INT
trap 'exit 129' HUP
if [[ $# == 3 && $1 == --new ]]; then
  [[ -f $2 && -r $2 ]] || { print -u2 "Недоступно ТЗ: $2"; exit 2; }
  snapshot=$(mktemp)
  cat < "$2" > "$snapshot"
  zsh -f "$here/audit.zsh" --spec "$snapshot" || exit 2
  shift 2
elif [[ $# != 1 ]]; then
  print -u2 "Использование: resume.zsh [--new SPEC] DEST"
  exit 2
fi
state=$(zsh -f "$here/inspect-project.zsh" "$1") || exit 2
if [[ -n $snapshot ]]; then
  case "$state" in
    missing|empty)
      if [[ $state == missing ]]; then
        mkdir -p -- "${1:a:h}"
        zsh -f "$here/destination.zsh" --check "$1" >/dev/null
        mkdir -- "${1:a}"
      fi
      root=${1:A}
      tmp=$(mktemp "$root/.resume.XXXXXXXX")
      cat "$snapshot" > "$tmp"
      ln "$tmp" "$root/spec.json"
      unlink "$tmp"
      tmp=''
      state=$(zsh -f "$here/inspect-project.zsh" "$1") || exit 2 ;;
    *)
      cmp -s "$snapshot" "$1/spec.json" ||
        { print -u2 "spec.json отличается. Сначала согласуйте изменения."; exit 2; } ;;
  esac
fi
case "$state" in
  structured) print "Каркас уже прошёл аудит. Перейдите к функциональной проверке."; exit 0 ;;
  partial|partial$'\n'*) ;;
  *) print -u2 "Сначала подготовьте согласованный spec.json. Состояние: $state"; exit 2 ;;
esac
root=${1:A}
spec=$root/spec.json
required=$(zsh -f "$here/audit.zsh" --required "$spec")
source "$here/render-standard.zsh"
for rel in "${(@f)state}"; do
  [[ $rel != partial ]] || continue
  file=$root/$rel
  if ! mkdir -p "$file:h"; then
    print -ru2 -- "blocked: не удалось создать каталог $file:h для $rel."
    print -ru2 -- "Спецификация сохранена: $spec."
    print -ru2 -- "При отказе песочницы запросите штатный доступ к указанному пути и повторите:"
    printf "zsh -f %q %q\n" "$here/resume.zsh" "$root" >&2
    exit 2
  fi
  [[ ${file:h:A} == "$file:h" && ! -e $file && ! -L $file ]] || exit 2
  case $rel in
    AGENTS.md|acceptance.md|STATUS.md|.gitignore|.agents/skills/doctor/*) ;;
    .agents/skills/*/SKILL.md)
      if ! /usr/bin/plutil -type "${task_keys[$rel]}.input" "$spec" >/dev/null 2>&1; then
        print -r -- "Создайте файл по ТЗ: $file"
        continue
      fi ;;
    *) print -r -- "Создайте файл по ТЗ: $file"; continue ;;
  esac
  tmp=$(mktemp "$file:h/.resume.XXXXXXXX")
  render "$rel" > "$tmp"
  [[ -s $tmp ]] || exit 2
  # Создание через жёсткую ссылку исключает замену существующего файла.
  ln "$tmp" "$file"
  unlink "$tmp"
  tmp=''
  print -r -- "Добавлен $rel"
done
if /usr/bin/plutil -type integrations "$spec" >/dev/null 2>&1; then
  waiting=$(zsh -f "$here/audit.zsh" --blocked "$spec")
  if [[ -n $waiting ]]; then
    print 'Только независимые операции. После решения обновите spec.json и повторите resume.zsh без --new.'
    exit 0
  fi
fi
print 'Стандартный каркас готов. Завершите предметные операции, аудит и проверку результата. Обновите STATUS.md.'
