#!/bin/zsh -f
# Восстановление только стандартных файлов по согласованному ТЗ.
set -eu
here=${0:A:h}
assets=$here:h/assets
[[ $# == 1 ]] || { print -u2 "Укажите абсолютный путь проекта"; exit 2; }
state=$(zsh -f "$here/inspect-project.zsh" "$1") || exit 2
case "$state" in
  structured) print "Каркас уже прошёл аудит. Перейдите к функциональной проверке."; exit 0 ;;
  partial$'\n'*) ;;
  *) print -u2 "Сначала подготовьте согласованный spec.json. Состояние: $state"; exit 2 ;;
esac
root=${1:A}
spec=$root/spec.json
required=$(zsh -f "$here/audit.zsh" --required "$spec")
links=''
checks=''
for rel in "${(@f)required}"; do
  case $rel in
    .agents/skills/doctor/references/files.md|.agents/skills/doctor/SKILL.md) ;;
    .agents/skills/doctor/references/*.md)
      checks+="[${rel:t:r}](references/$rel:t) " ;;
    .agents/skills/*/SKILL.md)
      links+="[$rel:h:t]($rel) " ;;
  esac
done
render() {
  local line
  case $1 in
    AGENTS.md)
      while IFS= read -r line; do
        if [[ $line == '$goal' ]]; then
          /usr/bin/plutil -extract goal raw "$spec" || return 1
        else
          print -r -- "${line//\$skills/${links% }}"
        fi
      done < "$assets/AGENTS.md" ;;
    acceptance.md) /usr/bin/plutil -extract test raw "$spec" ;;
    STATUS.md) print 'Восстановление начато. Проверьте структуру и выполните приёмку.' ;;
    .gitignore) printf '%s\n' '.env*' '.venv/' '.codex/' 'output/' '__pycache__/' ;;
    .agents/skills/doctor/SKILL.md)
      while IFS= read -r line; do
        if [[ $line == '$checks' ]]; then print -r -- "${checks% }"; else print -r -- "$line"; fi
      done < "$assets/doctor/SKILL.md.in" ;;
    .agents/skills/doctor/*) cat "$assets/${1#.agents/skills/}" ;;
  esac
}
tmp=''
trap 'if [[ -n $tmp ]]; then unlink "$tmp"; fi' EXIT
for rel in "${(@f)state}"; do
  case $rel in
    AGENTS.md|acceptance.md|STATUS.md|.gitignore|.agents/skills/doctor/*) ;;
    partial) continue ;;
    *) print -r -- "Подготовьте по ТЗ: $rel"; continue ;;
  esac
  file=$root/$rel
  mkdir -p "$file:h"
  [[ ${file:h:A} == "$file:h" && ! -e $file && ! -L $file ]] || exit 2
  tmp=$(mktemp "$file:h/.resume.XXXXXXXX")
  render "$rel" > "$tmp"
  [[ -s $tmp ]] || exit 2
  # Создание через жёсткую ссылку исключает замену существующего файла.
  ln "$tmp" "$file"
  unlink "$tmp"
  tmp=''
  print -r -- "Добавлен $rel"
done
print 'Завершите предметные операции, аудит и проверку результата. Обновите STATUS.md.'
