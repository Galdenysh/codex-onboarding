#!/bin/zsh -f
set -eu
here=${0:A:h}
registry=$here/../../integrations/assets/registry.json
fail() { print -ru2 -- "$1"; exit 1; }
field() {
  local value
  value=$(/usr/bin/plutil -extract "$2" raw -expect "$3" "$1" 2>/dev/null) || return 1
  [[ -n ${value//[[:space:]]/} ]] || return 1
  print -r -- "$value"
}
required() { field "$@" || fail "Проверьте $2 ($3) в $1"; }
root=''
connections=""
if [[ $# == 3 && $1 == --connections ]]; then
  connections=${2:a}
  shift 2
fi
required_paths=(AGENTS.md STATUS.md acceptance.md spec.json .gitignore)
if [[ $# == 2 && ( $1 == --blocked || $1 == --spec || $1 == --required ) ]]; then
  spec=${2:a}
elif [[ $# == 1 && -d $1 ]]; then
  root=${1:A}
  spec=$root/spec.json
else
  fail 'Укажите каталог проекта, --spec FILE или --connections FILE DEST'
fi
ensure_file() {
  local file=$1
  [[ -f $file && -s $file && ${file:A} == "$root"/* ]] || fail "Недоступен файл проекта: $file"
}
if [[ -n $root ]]; then
  for rel in AGENTS.md STATUS.md acceptance.md spec.json; do ensure_file "$root/$rel"; done
fi
[[ -f $spec && -r $spec ]] || fail "Недоступен файл ТЗ: $spec"
# plutil принимает только непустой путь ключа. Оборачиваем корневой объект в памяти.
keys=$({ printf '{"spec":'; cat "$spec"; printf '\n}'; } |
  /usr/bin/plutil -extract spec raw -expect dictionary - 2>/dev/null) ||
  fail "spec.json: ожидается объект JSON"
for prop in "${(@f)keys}"; do
  case $prop in
    goal|test|integrations|python|skills|template_version|'') ;;
    *) fail "spec.json: неизвестное поле $prop" ;;
  esac
done
if /usr/bin/plutil -type template_version "$spec" >/dev/null 2>&1; then
  required "$spec" template_version integer >/dev/null
fi
required "$spec" goal string >/dev/null
required "$spec" test string >/dev/null
python=$(required "$spec" python bool)
count=$(required "$spec" skills array)
(( count > 0 )) || fail "skills: нужен хотя бы один навык"
# Validate decisions before checking files, including on the final delivery path.
typeset -A names servers blocked linked services mcp_choices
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
        if [[ $1 == --blocked || -n $root ]]; then print -ru2 -- "$reason ($dep)"; fi
      fi
    done
  done
fi
if [[ -n $root && ${#blocked} -gt 0 ]]; then
  fail "Доступ не согласован. Завершите независимые задачи и сверьте spec.json с решением пользователя."
fi
for ((i=0; i<count; i++)); do
  key=skills.$i
  props=$(required "$spec" "$key" dictionary)
  for prop in "${(@f)props}"; do
    case $prop in
      name|description|steps|mcp) ;;
      *) fail "Неизвестное поле $key.$prop" ;;
    esac
  done
  name=$(required "$spec" "$key.name" string)
  [[ $name =~ '^[a-z][a-z0-9-]{0,62}$' && $name != doctor && -z ${names[$name]-} ]] || fail "$key.name: недопустимое или повторное имя $name"
  names[$name]=1
  required_paths+=(".agents/skills/$name/SKILL.md")
  desc=$(required "$spec" "$key.description" string)
  [[ $desc != *$'\n'* && $desc != *$'\r'* ]] || fail "$key.description: нужна одна строка"
  required "$spec" "$key.steps" string >/dev/null
  typeset -A deps
  deps=()
  if /usr/bin/plutil -type "$key.mcp" "$spec" >/dev/null 2>&1; then
    n=$(required "$spec" "$key.mcp" array)
    for ((j=0; j<n; j++)); do
      id=$(required "$spec" "$key.mcp.$j" string)
      [[ $id =~ '^[a-zA-Z][a-zA-Z0-9_-]*$' ]] || fail "$key.mcp.$j: недопустимый ключ MCP"
      url=$(field "$registry" "$id" string) || fail "$key.mcp.$j: проверьте ключ $id в реестре MCP"
      [[ $url == https://* ]] || fail "Неверный URL в реестре"
      deps[$id]=$url
      servers[$id]=$url
    done
  fi
  if (( ${#deps} )); then required_paths+=(".agents/skills/$name/agents/openai.yaml"); fi
  if (( ${#deps} )) && [[ -n ${blocked[$name]-} ]]; then
    blocked[__plan]=1
  elif (( ${#deps} )) && [[ -n ${total_present-} && -z ${mcp_choices[$name]-} ]]; then
    fail "$name: нет согласованного способа mcp в integrations"
  fi
  [[ -n $root ]] || continue
  declaration=$root/.agents/skills/$name/agents/openai.yaml
  if (( ${#deps} == 0 )); then
    if [[ -e $declaration ]]; then
      ensure_file "$declaration"
      /usr/bin/plutil -lint "$declaration" >/dev/null || fail "Ожидается JSON в $declaration"
      if /usr/bin/plutil -type dependencies.tools "$declaration" >/dev/null 2>&1; then
        fail "Неожиданные зависимости $name"
      fi
    fi
    continue
  fi
  ensure_file "$declaration"
  n=$(required "$declaration" dependencies.tools array)
  (( n == ${#deps} )) || fail "Число зависимостей $name"
  for ((j=0; j<n; j++)); do
    tool=dependencies.tools.$j
    id=$(required "$declaration" "$tool.value" string)
    [[ $id =~ '^[a-zA-Z][a-zA-Z0-9_-]*$' && -n ${deps[$id]-} ]] || fail "Лишний MCP $name"
    [[ $(required "$declaration" "$tool.type" string) == mcp &&
       $(required "$declaration" "$tool.transport" string) == streamable_http &&
       $(required "$declaration" "$tool.url" string) == ${deps[$id]} ]] || fail "Несовпадение MCP $name"
    unset "deps[$id]"
  done
done
for dep in "${(@k)linked}"; do
  [[ -n ${names[$dep]-} ]] || fail "integrations: неизвестный навык $dep"
done
if [[ $1 == --blocked ]]; then
  for dep in "${(@k)blocked}"; do print -r -- "$dep"; done
  exit 0
fi
if [[ $1 == --required ]]; then
  d=.agents/skills/doctor
  required_paths+=("$d/SKILL.md" "$d/scripts/check.zsh" "$d/references/files.md" "$d/examples/retry.md")
  if [[ $python == true ]]; then required_paths+=("$d/references/python.md"); fi
  if (( ${#servers} )); then required_paths+=("$d/references/mcp.md" mcp-plan.toml); fi
  if [[ -n ${servers[googleSheets]-} ]]; then required_paths+=("$d/references/googleSheets.md"); fi
  printf "%s\n" "${required_paths[@]}"
  exit 0
fi
if [[ -z $root ]]; then print "Структура ТЗ проверена"; exit 0; fi
names[doctor]=1
skills=$root/.agents/skills
# The project reserves .agents for declared skills. Skill resources may have any format.
for entry in "$root/.agents"/*(ND); do
  [[ $entry == "$skills" ]] || fail "Лишний файл или каталог внутри .agents: ${entry#$root/}"
done
for entry in "$skills"/*(ND); do
  name=$entry:t
  [[ -d $entry && ! -L $entry && $name =~ "^[a-z][a-z0-9-]{0,62}$" && -n ${names[$name]-} ]] ||
    fail "Лишний файл или каталог среди навыков: ${entry#$root/}"
done
for name in ${(k)names}; do
  doc=$skills/$name/SKILL.md
  ensure_file "$doc"
  /usr/bin/awk -v name="$name" '
    NR==1 {if ($0!="---") exit 1; next}
    !body && /^---$/ {body=1; next}
    !body && /^name:/ {names++; if (NF==2 && $2==name) ok=1; next}
    !body && /^description:/ {
      descriptions++
      if ($0 !~ /^description:[[:space:]]+[^[:space:]]/) next
      sub(/^description:[[:space:]]+/, "")
      sub(/[[:space:]]+$/, "")
      if (/^"([^"\\]|\\["\\])+"$/ || /^\047([^\047]|\047\047)+\047$/) desc=1
      else if (!/^[!&*{}[\],#|>@`"%\047]/ && !/^[-?:]([[:space:]]|$)/ &&
               !/:([[:space:]]|$)/ && !/[[:space:]]#/ && tolower($0) !~ /^(null|true|false|~)$/) desc=1
      next
    }
    body && NF {content=1}
    END {if (!(names==1 && descriptions==1 && ok && desc && content)) exit 1}
  ' "$doc" || fail "Проверьте заголовок и инструкции $doc"
  grep -Fq "(.agents/skills/$name/SKILL.md)" "$root/AGENTS.md" || fail "Нет ссылки на $name"
done
doctor=$skills/doctor
if [[ -e $doctor/agents/openai.yaml ]]; then
  ensure_file "$doctor/agents/openai.yaml"
  /usr/bin/plutil -lint "$doctor/agents/openai.yaml" >/dev/null || fail "Ожидается JSON для метаданных doctor"
  if /usr/bin/plutil -type dependencies.tools "$doctor/agents/openai.yaml" >/dev/null 2>&1; then fail "Неожиданные зависимости doctor"; fi
fi
for rel in scripts/check.zsh references/files.md examples/retry.md; do ensure_file "$doctor/$rel"; done
if [[ $python == true ]]; then ensure_file "$doctor/references/python.md"; fi
if [[ -n ${servers[googleSheets]-} ]]; then ensure_file "$doctor/references/googleSheets.md"; fi
plan=$root/mcp-plan.toml
if (( ${#servers} )); then
  ensure_file "$doctor/references/mcp.md"
  ensure_file "$plan"
  expected=''
  for id in ${(ok)servers}; do
    expected+="[mcp_servers.$id]"$'\n'"url = \"${servers[$id]}\""$'\n'"enabled = false"$'\n'
  done
  [[ $(awk 'NF' "$plan") == ${expected%$'\n'} ]] || fail "Проверьте адреса и отключённые секции плана MCP"
elif [[ -s $plan ]]; then
  fail "Лишний план MCP"
fi
zsh -f "$here/validate-links.zsh" "$root"
if [[ -n $connections ]]; then
  total=$(required "$connections" connections array)
  typeset -A seen urls
  for ((i=0; i<total; i++)); do
    key=connections.$i
    id=$(required "$connections" "$key.name" string)
    url=$(required "$connections" "$key.url" string)
    [[ $id =~ "^[a-zA-Z][a-zA-Z0-9_-]*$" ]] || fail "$key.name: недопустимое имя"
    [[ -z ${seen[$id]-} ]] || fail "$key.name: повторное подключение $id"
    trusted=$(field "$registry" "$id" string) || fail "$key.name: неизвестный сервер $id"
    [[ $url == "$trusted" ]] || fail "$key.url: конфликт URL для $id"
    [[ -z ${urls[$url]-} ]] || fail "$key.url: адрес уже указан для ${urls[$url]}"
    seen[$id]=1
    urls[$url]=$id
    if [[ -z ${servers[$id]-} ]]; then print -r -- "Вне ТЗ: $id"; fi
  done
  for id in ${(ok)servers}; do
    if [[ -n ${seen[$id]-} ]]; then
      print -r -- "Найдено в списке: $id"
    else
      print -r -- "Отсутствует в списке: $id"
    fi
  done
fi
print "Структура и декларации проверены. После проверки рабочего результата продолжите передачу по onboarding."
