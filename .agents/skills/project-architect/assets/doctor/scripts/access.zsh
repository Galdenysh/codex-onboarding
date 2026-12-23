#!/bin/zsh -f
# Общая проверка для аудитора и самостоятельного проекта. Сеть не используется.
fail() { print -ru2 -- "$1"; exit 1; }
field() {
  local value
  value=$(/usr/bin/plutil -extract "$2" raw -expect "$3" "$1" 2>/dev/null) || return 1
  [[ -n ${value//[[:space:]]/} ]] || return 1
  print -r -- "$value"
}
required() { field "$@" || fail "Проверьте $2 ($3) в $1"; }
read_decisions() {
  local k item props prop service access decision reason method approved size j dep
  total=0
  total_present=""
  if /usr/bin/plutil -type integrations "$spec" >/dev/null 2>&1; then
    total_present=yes
    total=$(required "$spec" integrations array)
    for ((k=0; k<total; k++)); do
      item=integrations.$k
      props=$(required "$spec" "$item" dictionary)
      for prop in "${(@f)props}"; do
        case $prop in
          service|task|access|decision|method|approvedAccess|skills) ;;
          *) fail "$item: недопустимое поле. Исключите секреты и лишние данные." ;;
        esac
      done
      service=$(required "$spec" "$item.service" string)
      [[ $service =~ '^[[:alnum:]][[:alnum:] ._-]{0,79}$' ]] || fail "$item.service: нужно краткое название"
      [[ -z ${services[$service]-} ]] || fail "$item.service: повтор сервиса"
      services[$service]=1
      required "$spec" "$item.task" string >/dev/null
      access=$(required "$spec" "$item.access" string)
      [[ $access == (read|write|read-write|send|publish) ]] || fail "$item.access: проверьте права"
      decision=$(required "$spec" "$item.decision" string)
      reason=''
      case $decision in
        confirmed)
          method=$(required "$spec" "$item.method" string)
          [[ $method == (connector|mcp|api|browser|manual) ]] || fail "$item.method: неизвестный способ"
          approved=$(required "$spec" "$item.approvedAccess" string)
          if [[ $approved != "$access" ]]; then
            reason="ACCESS_CHANGED $service — права изменились. Подтверждаете новые права для этой задачи?"
          fi ;;
        pending|declined)
          for prop in method approvedAccess; do
            if /usr/bin/plutil -type "$item.$prop" "$spec" >/dev/null 2>&1; then
              fail "$item.$prop допустимо только после выбора"
            fi
          done
          if [[ $decision == pending ]]; then
            reason="ACCESS_PENDING $service — способ не выбран. Какой из предложенных вариантов вам подходит?"
          else
            reason="ACCESS_DECLINED $service — пользователь отказался. Не запрашивайте доступ повторно."
          fi ;;
        *) fail "$item.decision: ожидается pending, declined или confirmed" ;;
      esac
      size=$(required "$spec" "$item.skills" array)
      (( size > 0 )) || fail "$item.skills: укажите зависимые навыки"
      for ((j=0; j<size; j++)); do
        dep=$(required "$spec" "$item.skills.$j" string)
        [[ $dep =~ '^[a-z][a-z0-9-]{0,62}$' ]] || fail "$item.skills: проверьте имя"
        linked[$dep]=1
        if [[ $decision == confirmed && ${method-} == mcp ]]; then mcp_choices[$dep]=1; fi
        if [[ -n $reason ]]; then
          blocked[$dep]=1
          if [[ $1 == --blocked || ( -n $root && ( $1 != --project || $dep == ${skill-} ) ) ]]; then print -ru2 -- "$reason ($dep)"; fi
        fi
      done
    done
  fi
}

# При загрузке аудитором нужны только функции.
[[ $ZSH_EVAL_CONTEXT == toplevel ]] || return 0
set -eu
spec=${0:A:h:h:h:h:h}/spec.json
root=${spec:h}
typeset -A blocked linked services mcp_choices
[[ $# == 1 && $1 =~ '^[a-z][a-z0-9-]{0,62}$' ]] || fail 'Укажите имя навыка из spec.json'
skill=$1
read_decisions --project
[[ -n ${linked[$skill]-} ]] || fail "Для $skill нет описания доступа в spec.json"
[[ -z ${blocked[$skill]-} ]] || fail "Приостановите $skill до согласования доступа"
print -r -- "Способ и права для $skill согласованы по spec.json. Вход и доступ к данным проверяйте отдельно."
