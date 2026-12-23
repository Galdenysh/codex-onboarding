#!/bin/zsh -f
set -eu
here=${0:A:h}
original=("$@")
temp=''
TRAPEXIT() {
  local result=$?
  (( ZSH_SUBSHELL == 0 )) || return 0
  if [[ -n $temp ]]; then unlink "$temp"; fi
  if (( result )); then
    printf 'FINISH_FAILED %s — сверьте причину выше и состояние проекта. Повтор после исправления: zsh -f %q' "${original[1]:-проект}" "$here/finish.zsh" >&2
    printf ' %q' "${original[@]}" >&2
    if [[ ${original[2]:-} == - ]]; then printf ' < "$CHECKS"' >&2; fi
    print -u2
  fi
}
fail() { print -ru2 -- "$1"; exit 1; }
(( $# >= 2 )) && [[ $1 == /* && -d $1 ]] || fail 'Нужны проект, файл проверок и пути результатов.'
root=${1:A}
if [[ $2 == - ]]; then
  checks=$(mktemp)
  temp=$checks
  cat > "$checks"
else
  checks=${2:A}
fi
shift 2
entries=()
local_mode=0
if [[ ${1:-} == --local ]]; then
  local_mode=1
  entries=(run.zsh)
  shift
elif [[ ${1:-} == --skills-only ]]; then
  shift
else
  while [[ ${1:-} == --entry && $# -ge 2 ]]; do
    [[ -s $root/$2 ]] || fail "Пустой или отсутствующий обработчик: $2"
    entries+=("$2")
    shift 2
  done
  (( ${#entries} )) || fail 'Укажите --entry относительный-путь для обработчика или --skills-only для проекта без отдельного кода.'
fi
[[ $checks != "$root"/* && -f $checks && -s $checks ]] || fail 'Укажите файл проверок вне проекта.'
zsh -f "$here/../../project-architect/scripts/audit.zsh" "$root"
zsh -f "$here/../../version-control/scripts/prepare-repository.zsh" "$root"
cd "$root"
if (( local_mode )); then
  [[ -z $(git ls-files --stage) && -z $(git for-each-ref --count=1) ]] || fail 'Есть локальная история или индекс. Сверьте изменения и используйте --entry run.zsh.'
fi
if zsh -f "$here/evidence.zsh" "$root" "$checks"; then
  :
else
  rc=$?
  (( rc == 3 )) || exit "$rc"
  [[ -f $root/STATUS.md && ! -L $root/STATUS.md ]] || exit 1
  note=$(printf 'Приёмка не завершена. Рабочая версия не подтверждена.\n%s' "$(<"$checks")")
  if [[ $(<"$root/STATUS.md") != *"$note" ]]; then
    printf "\n## Частичная проверка от %s\n\n%s\n" "$(date +%F)" "$note" >> "$root/STATUS.md"
  fi
  exit 3
fi
arch=$here/../../project-architect/scripts
required=$(zsh -f "$arch/audit.zsh" --required "$root/spec.json")
if (( local_mode )); then
  [[ -s run.zsh && ! -L run.zsh && -d output && ! -L output && ${1:-} == output ]] || fail 'Проверьте run.zsh и папку output.'
  allowed=("${(@f)required}" run.zsh)
  pending=$(git ls-files --others --exclude-standard)
  for rel in "${(@f)pending}"; do
    (( ${allowed[(Ie)$rel]} )) ||
      fail "Проверьте файл вне списка проекта: $rel. Если владелец просит исключить этот файл из истории, сохраните его на месте, добавьте точный путь в .gitignore и повторите завершение."
  done
  git add -- "${allowed[@]}"
fi
git diff --quiet || fail 'Сверьте изменения вне индекса.'
[[ -z $(git ls-files --others --exclude-standard) ]] || fail 'Проверьте несохранённые файлы и исключения.'
[[ -z $(git ls-files -ci --exclude-standard) ]] || fail 'В истории есть исключённые файлы.'
files=("${(@f)required}" "${entries[@]}")
for script in .agents/skills/*/scripts/**/*(ND.); do
  [[ $script == */__pycache__/* || $script == *.pyc || $script == */.DS_Store ]] && continue
  files+=("$script")
done
python=$(/usr/bin/plutil -extract python raw -expect bool spec.json)
if [[ $python == true ]]; then
  [[ -s pyproject.toml && -s uv.lock ]] || fail "Проверьте pyproject.toml и uv.lock."
  files+=(pyproject.toml uv.lock)
fi
for rel in "${files[@]}"; do
  [[ -n $rel && $rel != /* && /$rel/ != */../* && -f $rel && ${rel:A} == "$root/$rel" ]] ||
    fail "Нужен обычный файл внутри проекта: $rel"
  git --literal-pathspecs ls-files --error-unmatch -- "$rel" >/dev/null ||
    fail "Обязательный файл отсутствует в индексе: $rel"
done
git diff --cached --check
git var GIT_AUTHOR_IDENT >/dev/null
git var GIT_COMMITTER_IDENT >/dev/null
zsh -f "$here/../../project-architect/scripts/check-delivery.zsh" --record-checks "$checks" "$root" "$@"
git add -- STATUS.md
git diff --cached --check
tree=$(git write-tree)
git commit -qm 'Проект прошёл приёмку'
[[ $(git rev-parse 'HEAD^{tree}') == "$tree" ]] || fail 'Состав версии изменился при сохранении. Повторите приёмку.'
version=$(git rev-parse HEAD)
git tag "verified/$version" "$version"
[[ $(git rev-parse "refs/tags/verified/$version") == "$version" ]] || exit 1
printf '\nПроверенная версия %s\n' "$version" >> STATUS.md
git commit -qm 'Записана проверенная версия' -- STATUS.md
print -r -- "Сохранена проверенная версия $version"
