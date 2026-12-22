#!/bin/zsh -f
set -eu
here=${0:A:h}
fail() { print -ru2 -- "$1"; exit 1; }
prepare=0
if [[ ${1:-} == --prepare-history ]]; then
  prepare=1
  shift
fi
checks=''
if [[ ${1:-} == --record-checks ]]; then
  [[ -n ${2:-} ]] || fail 'Укажите файл проверок.'
  checks=$2
  shift 2
fi
(( $# >= 1 )) && [[ -d $1 ]] || fail 'Укажите каталог проекта и фактические относительные пути результатов.'
root=${1:A}
shift
zsh -f "$here/audit.zsh" "$root" || exit 1
if (( prepare )); then
  zsh -f "$here/../../version-control/scripts/prepare-repository.zsh" "$root" || exit 1
fi

failed=0
initial='Восстановление начато. Проверьте структуру и выполните приёмку.'
if [[ -z $checks ]] && { [[ $(<"$root/STATUS.md") == "$initial" ]] || ! grep -q '[^[:space:]]' "$root/STATUS.md"; }; then
  print -ru2 -- 'STATUS.md: запишите выполненные проверки, их результаты и оставшиеся ограничения.'
  failed=1
fi

if (( $# )); then
  repo=$(git -C "$root" rev-parse --show-toplevel 2>/dev/null) ||
    fail 'Сначала подготовьте локальный репозиторий проекта по навыку version-control.'
  [[ ${repo:A} == "$root" ]] || fail 'Git относится к другой папке. Проверьте границы проекта.'
fi
for rel in "$@"; do
  [[ -n $rel && $rel != /* && /$rel/ != */../* && /$rel/ != */./* ]] ||
    fail "Нужен относительный путь внутри проекта: $rel"
  file=$root/$rel
  [[ -e $file && ${file:A} == "$root"/* ]] || fail "Результат отсутствует или находится вне проекта: $rel"
  [[ $rel != .agents && $rel != .agents/* && ${file:A} != "$root/.agents" && ${file:A} != "$root/.agents"/* ]] ||
    fail "Переместите рабочие результаты из .agents: $rel"
  tracked=$(git --literal-pathspecs -C "$root" ls-files -- "$rel") || exit 1
  if [[ -n $tracked ]]; then
    print -ru2 -- "Git уже отслеживает результат: $rel. Проверьте состав сохраняемых файлов."
    failed=1
  elif ! git -C "$root" check-ignore -q -- "$rel"; then
    print -ru2 -- "Результат не исключён из Git: $rel. Проверьте .gitignore."
    failed=1
  fi
done
(( failed == 0 )) || exit 1
if [[ -n $checks ]]; then
  zsh -f "$here/../../onboarding/scripts/record-checks.zsh" "$root" "$checks"
fi
print 'Проверены структура, запись о приёмке и указанные пути результатов.'
