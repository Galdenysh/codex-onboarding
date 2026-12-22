#!/bin/zsh -f
set -eu
script=${0:A:h:h}/scripts/report-status.zsh

expect_report() {
  local expected=$1 report
  shift
  report=$(zsh -f "$script" "$@")
  [[ $report == "$expected" ]] || {
    print -ru2 -- "$report"
    exit 1
  }
}

expect_report $'- План — подтверждено\n- Подключение — не проверено\n- Авторизация — не проверено\n- Чтение — не проверено' \
  confirmed unchecked unchecked unchecked
expect_report $'- План — подтверждено\n- Подключение — подтверждено\n- Авторизация — проверка не прошла\n- Чтение — не проверено' \
  confirmed confirmed failed unchecked
expect_report $'- План — подтверждено\n- Подключение — подтверждено\n- Авторизация — подтверждено\n- Чтение — проверка не прошла' \
  confirmed confirmed confirmed failed
expect_report $'- План — подтверждено\n- Подключение — подтверждено\n- Авторизация — не требуется\n- Чтение — подтверждено' \
  confirmed confirmed not-required confirmed
expect_report $'- План — подтверждено\n- Подключение — подтверждено\n- Авторизация — подтверждено\n- Чтение — подтверждено' \
  confirmed confirmed confirmed confirmed

reject_report() {
  local report result=0
  report=$(zsh -f "$script" "$@" 2>/dev/null) || result=$?
  [[ $result == 2 && -z $report ]]
}
reject_report confirmed confirmed confirmed
reject_report confirmed confirmed confirmed bogus
reject_report confirmed confirmed confirmed not-required
print 'OK: статусы проверяются и выводятся отдельно'
