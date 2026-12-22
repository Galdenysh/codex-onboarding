#!/bin/zsh -f
set -eu
fail() { print -ru2 -- "$1"; exit 1; }
[[ $# == 1 && $1 == /* && -d $1 ]] || fail 'Укажите абсолютный путь существующего проекта.'
root=${1:A}
[[ -f $root/spec.json && -f $root/AGENTS.md ]] || fail 'Сначала подготовьте каркас проекта.'
if repo=$(git -C "$root" rev-parse --show-toplevel 2>/dev/null); then
  [[ ${repo:A} == "$root" ]] || fail "Папка находится внутри другого репозитория: $repo"
  print 'Локальная история проекта уже подготовлена.'
  exit 0
fi
parent=$root
while true; do
  [[ ! -e $parent/.git && ! -L $parent/.git ]] ||
    fail "Проверьте существующий Git в $parent."
  [[ $parent == / ]] && break
  parent=$parent:h
done
[[ $(git -C "$root" rev-parse --is-bare-repository 2>/dev/null || true) != true ]] ||
  fail 'Эта папка уже используется как отдельное хранилище Git.'
git -C "$root" init -q || fail "Не удалось подготовить локальный Git в $root."
[[ $(git -C "$root" rev-parse --show-toplevel) == "$root" ]] || fail 'Не удалось подтвердить корень Git.'
print 'Локальная история проекта подготовлена.'
