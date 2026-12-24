#!/bin/zsh -f
# Чтение состояния. Код 2 запрещает автоматическое продолжение.
set -eu
here=${0:A:h}
stop() { print -ru2 -- "$1"; exit 2; }
[[ $# == 1 && $1 == /* && /$1/ != */../* && /$1/ != */./* ]] || stop "blocked: нужен абсолютный путь без . и .."
dest=${1:a}
next_new() {
  print -ru2 -- "Для одного локального обработчика zsh используйте .agents/skills/onboarding/scripts/local.zsh. Для остальных проектов создайте временный SPEC и выполните:"
  printf 'zsh -f %q --new "$SPEC" %q\n' "$here/resume.zsh" "$dest" >&2
}
[[ ! -L $dest ]] || stop "blocked: каталог назначения является ссылкой"
if [[ ! -e $dest ]]; then
  zsh -f "$here/destination.zsh" --check "$dest" >/dev/null || stop "blocked: путь недоступен"
  next_new
  print missing
  exit 0
fi
[[ -d $dest ]] || stop "foreign: путь занят файлом"
dest=${dest:A}
root=${here:h:h:h:h}
[[ $dest != / && $dest != "$root" && $dest != "$root"/* ]] || stop "blocked: недопустимое расположение"
[[ -r $dest && -x $dest && -w $dest ]] || stop "blocked: проверьте доступ"
parent=$dest:h
while [[ $parent != / ]]; do
  [[ ! -e $parent/.git && ! -L $parent/.git ]] || stop "blocked: внутри другого репозитория"
  parent=$parent:h
done
entries=("$dest"/*(ND))
if (( ! ${#entries} )); then next_new; print empty; exit 0; fi
spec=$dest/spec.json
[[ ! -L $spec ]] || stop "blocked: spec.json является ссылкой"
[[ -e $spec ]] || stop "foreign: нет spec.json, проверьте принадлежность папки"
[[ -f $spec && -r $spec ]] || stop "review: недоступна спецификация"
list=$(zsh -f "$here/audit.zsh" --required "$spec") || stop "review: исправьте ТЗ без замены оригинала"
missing=()
waiting=''
if /usr/bin/plutil -type integrations "$spec" >/dev/null 2>&1; then
  waiting=$(zsh -f "$here/audit.zsh" --blocked "$spec") || stop "review: проверьте подключения"
fi
for rel in "${(@f)list}"; do
  file=$dest/$rel
  while [[ $file != $dest ]]; do
    [[ ! -L $file ]] || stop "blocked: ссылка в пути $rel"
    if [[ $file != "$dest/$rel" && -e $file && ! -d $file ]]; then stop "review: конфликт пути $rel"; fi
    file=$file:h
  done
  file=$dest/$rel
  if [[ ! -e $file ]]; then
    case $rel in
      .agents/skills/*)
        skill=${rel#.agents/skills/}
        skill=${skill%%/*}
        [[ $'\n'$waiting$'\n' != *$'\n'$skill$'\n'* ]] || continue ;;
      mcp-plan.toml) [[ $waiting != *__plan* ]] || continue ;;
    esac
    missing+=("$rel")
  elif [[ ! -f $file || ! -r $file || ! -s $file ]]; then
    stop "review: проверьте существующий файл $rel"
  fi
done
if [[ -e $dest/.git ]]; then
  [[ -d $dest/.git && ! -L $dest/.git ]] || stop "review: проверьте расположение Git"
  changes=$(git --no-optional-locks -C "$dest" -c core.fsmonitor=false status --porcelain --untracked-files=normal) || stop "review: Git недоступен"
  if [[ -n $changes ]]; then
    print -r -- "$changes" >&2
    # При первой настройке нет базы сравнения. Добавляем только недостающее.
    tracked=$(git -C "$dest" ls-files --stage) || stop "review: индекс Git недоступен"
    refs=$(git -C "$dest" for-each-ref --count=1) || stop "review: история Git недоступна"
    if [[ -n $tracked || -n $refs || ! -s $dest/AGENTS.md || ! -s $dest/.gitignore ]] ||
       ! git -C "$dest" symbolic-ref -q HEAD >/dev/null ||
       git -C "$dest" rev-parse --verify -q HEAD >/dev/null; then
      stop "modified: сначала сверьте изменения, включая намеренные удаления"
    fi
    print -u2 "Первое сохранение ещё не выполнено. Сохраните все имеющиеся файлы и сверьте их перед добавлением в индекс."
  fi
else
  print -u2 "Нет базы сравнения Git. Сохраните все существующие файлы."
fi
# Compare with current templates for diagnosis only. Existing files are always retained.
assets=$here:h/assets
required=$list
source "$here/render-standard.zsh"
for rel in "${(@f)list}"; do
  case $rel in
    AGENTS.md|acceptance.md|.agents/skills/doctor/*) ;;
    *) continue ;;
  esac
  [[ -f $dest/$rel ]] || continue
  expected=$(render "$rel") || stop "review: не удалось прочитать шаблон $rel"
  actual=$(cat "$dest/$rel") || stop "review: не удалось прочитать $rel"
  if [[ $actual != "$expected" ]]; then
    print -ru2 -- "template-diff: $rel отличается от текущего шаблона. Сохраните файл и сверьте изменение с владельцем или согласованной версией."
  fi
done
if [[ -n $waiting ]] || (( ${#missing} )); then
  print partial
  (( ${#missing} )) || exit 0
  print -ru2 -- "Ниже перечислено, ЧЕГО НЕ ХВАТАЕТ. Создайте недостающие файлы. Отсутствие AGENTS.md или .agents ожидаемо."
  print -ru2 -- "Шаблоны в онбордере: $here:h/assets. Путь назначения: $dest"
  for rel in "${missing[@]}"; do
    case $rel in
      AGENTS.md) src=AGENTS.md.in ;;
      .agents/skills/doctor/SKILL.md) src=doctor/SKILL.md.in ;;
      .agents/skills/doctor/*) src=${rel#.agents/skills/} ;;
      *) continue ;;
    esac
    print -ru2 -- "$here:h/assets/$src -> $dest/$rel"
  done
  printf '%s\n' "${missing[@]}"
  exit 0
fi
if /usr/bin/plutil -type dependencies.system.0 "$spec" >/dev/null 2>&1 &&
   ! zsh -f "$here/../assets/doctor/scripts/dependencies.zsh" --check "$spec"; then
  print -ru2 'Проверьте программы по environment. Файлы проекта сохранены.'
  print partial
  exit 0
fi
zsh -f "$here/audit.zsh" "$dest" >/dev/null || stop "review: расхождение при аудите"
print structured
