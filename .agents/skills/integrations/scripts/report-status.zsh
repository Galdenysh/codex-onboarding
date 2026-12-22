#!/bin/zsh -f
set -eu

if (( $# != 4 )); then
  print -ru2 -- 'Укажите четыре статуса в порядке: план, подключение, авторизация, чтение.'
  exit 2
fi

labels=('План' 'Подключение' 'Авторизация' 'Чтение')
lines=()
for ((i = 1; i <= 4; i++)); do
  case ${argv[i]} in
    confirmed) result='подтверждено' ;;
    failed) result='проверка не прошла' ;;
    unchecked) result='не проверено' ;;
    not-required)
      if (( i != 3 )); then
        print -ru2 -- 'Статус not-required допускается только для авторизации.'
        exit 2
      fi
      result='не требуется' ;;
    *)
      print -ru2 -- "Недопустимый статус для этапа «${labels[i]}»."
      exit 2 ;;
  esac
  lines+=("- ${labels[i]} — $result")
done
printf '%s\n' "${lines[@]}"
