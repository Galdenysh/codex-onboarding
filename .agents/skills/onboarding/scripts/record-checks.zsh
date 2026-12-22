#!/bin/zsh -f
set -eu
if [[ $# != 2 || $1 != /* || ! -d $1 || ! -f $2 || ! -r $2 ]] ||
   ! grep -q '[^[:space:]]' "$2"; then
  print -ru2 -- 'Укажите абсолютный путь проекта и непустой файл с результатами проверок.'
  exit 2
fi
root=${1:A}
status_file=$root/STATUS.md
[[ -f $status_file && ! -L $status_file && ! $2 -ef $status_file ]] || exit 2
{
  printf '\n## Проверки от %s\n\n' "$(date +%F)"
  cat -- "$2"
  printf '\n'
} >> "$status_file"
