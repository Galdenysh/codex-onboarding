#!/bin/zsh -f
set -eu
fail() { print -ru2 -- "$1"; exit 2; }
root=${0:A:h:h:h:h:h}
(( $# == 1 || $# == 2 )) || fail "Укажите имя и при необходимости родительскую папку"
if [[ $1 == --check ]]; then
  [[ $# == 2 && $2 == /* ]] || fail "Нужен абсолютный путь"
  target=$2
else
  [[ $1 =~ '^[a-z][a-z0-9-]{0,62}$' ]] || fail "Имя должно начинаться с буквы и содержать только a-z, цифры и дефис"
  if (( $# == 2 )); then
    parent=$2
  elif [[ -d $HOME/Documents/Projects ]]; then
    parent=$HOME/Documents/Projects
  elif [[ -d $HOME/Projects ]]; then
    parent=$HOME/Projects
  else
    parent=$HOME/Documents/Projects
  fi
  [[ $parent == /* ]] || fail "Нужен абсолютный путь"
  target=$parent/$1
fi
[[ /$target/ != */../* && /$target/ != */./* ]] || fail "Укажите путь без . и .."
[[ ! -e $target && ! -L $target ]] || fail "Путь занят: $target"
target=${target:A}
ancestor=$target
while [[ ! -e $ancestor ]]; do
  [[ ! -L $ancestor ]] || fail "Недействительная ссылка"
  ancestor=${ancestor:h}
done
[[ -d $ancestor ]] || fail "Это не папка: $ancestor"
dir=$ancestor
while true; do
  [[ ! $dir -ef $root && ! -e $dir/.git ]] || fail "Выберите папку вне онбордера и других Git-репозиториев"
  [[ $dir == / ]] && break
  dir=${dir:h}
done
if [[ ! -w $ancestor || ! -x $ancestor ]]; then
  print -ru2 -- "Для создания проверьте доступ к $ancestor"
  if [[ $1 == --check ]]; then exit 2; fi
fi
print -r -- "$target"
