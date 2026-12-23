#!/bin/zsh -f
set -eu
root=${1:A}
checks=${2:A}
spec=$root/spec.json
get() { /usr/bin/plutil -extract "$1" raw -expect "$2" "$spec"; }
# Вызывается после аудита. Отчёт содержит наблюдения, команды из него не исполняются.
missing=()
mapped=""
count=$(get skills array)
for ((i=0; i<count; i++)); do
  if /usr/bin/plutil -type "skills.$i.check" "$spec" >/dev/null 2>&1; then
    name=$(get "skills.$i.name" string)
    criteria=$(get "skills.$i.check" string)
    ids=$(awk '/^R[0-9]+ / {printf "%s ", $1}' <<< "$criteria")
    mapped+="$ids"
    awk -v ids="$ids" -F ' *[|] *' -v key="CHECK $name" '
      BEGIN {n=split(ids, list, " ")}
      $1==key {
        split($2, fields, " ")
        covered[fields[1]]=1
        seen++
        if (NF!=4 || $2 !~ /[^[:space:]]/ || $3 !~ /[^[:space:]]/ || "x"$3!="x"$4) bad++
      }
      END {
        for (i=1; i<=n; i++) if (list[i]!="" && !covered[list[i]]) bad++
        exit (!seen || bad)
      }' "$checks" || missing+=("CHECK_FAILED .agents/skills/$name/SKILL.md — сверьте вход, ожидаемое и фактическое значения по инструкции.")
  fi
done
test_text=$(get test string)
for id in ${(f)"$(awk '/^R[0-9]+ / {print $1}' <<< "$test_text")"}; do
  [[ " $mapped" == *" $id "* ]] || missing+=("UNMAPPED spec.json — укажите $id в check соответствующего навыка.")
done
if /usr/bin/plutil -type integrations "$spec" >/dev/null 2>&1; then
  count=$(get integrations array)
  for ((i=0; i<count; i++)); do
    method=$(get "integrations.$i.method" string)
    [[ $method != manual ]] || continue
    service=$(get "integrations.$i.service" string)
    access=$(get "integrations.$i.access" string)
    awk -F ' *[|] *' -v id="$service" -v method="$method" -v rights="$access" '
      $1=="ACCESS" && $2==id {
        seen++
        if (NF==6 && $3==method && $4==rights && $5=="confirmed" && $6 ~ /[^[:space:]]/) ok++
      }
      END {exit !(seen==1 && ok==1)}' "$checks" ||
      missing+=("ACCESS_UNVERIFIED spec.json integrations.$i — проверьте реальный доступ к $service ($method, $access) и запишите наблюдение.")
  done
fi
if [[ -f $root/mcp-plan.toml ]]; then
  while IFS= read -r line; do
    [[ $line == '[mcp_servers.'*']' ]] || continue
    id=${line#*.}
    id=${id%\]}
    awk -v id="$id" '$1=="MCP" && $2==id {
      count++
      if (NF==6 && $3=="confirmed" && $4=="confirmed" &&
          ($5=="confirmed" || $5=="not-required") && $6=="confirmed") ok=1
    } END {exit !(count==1 && ok)}' "$checks" ||
      missing+=("MCP_UNVERIFIED mcp-plan.toml — подтвердите все этапы MCP для $id.")
  done < "$root/mcp-plan.toml"
fi
if (( ${#missing} )); then
  printf '%s\n' "${missing[@]}" >&2
  exit 3
fi
