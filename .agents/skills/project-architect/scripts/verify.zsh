#!/bin/zsh -f
set -eu
here=${0:A:h}
root=${1:-.}
cd -- "$root"
base=.agents/skills
fail() { print -ru2 -- "$1"; exit 1; }
[[ -f $base/onboarding/SKILL.md ]] || fail "Отсутствует точка входа onboarding"
edges=$(zsh -f "$here/validate-links.zsh" . --edges) || exit 1
skills=()
resources=()
for dir in "$base"/*(N-/); do
  name=$dir:t
  doc=$dir/SKILL.md
  [[ $name =~ '^[a-z][a-z0-9-]{0,62}$' && -f $doc ]] || fail "Проверьте имя и наличие $doc"
  /usr/bin/awk -v expected="$name" '
    NR==1 {if ($0!="---") exit 1; next}
    !body && /^---$/ {body=1; next}
    !body && /^name:/ {names++; if ($2==expected && NF==2) ok=1}
    !body && /^description:/ {descs++; if ($0 ~ /^description:[[:space:]]+[^[:space:]|>]/ && $2!="\"\"") desc=1}
    body && NF {content=1}
    END {if (!(names==1 && descs==1 && ok && desc && content)) exit 1}
  ' "$doc" || fail "Проверьте name, description и текст инструкций в $doc"
  skills+=("$doc")
  resources+=("$dir"/{scripts,references,examples,assets}/**/*(N-.))
done
{
  printf 'skill\t%s\n' "${skills[@]}"
  for file in "${resources[@]}"; do printf 'resource\t%s\n' "$file"; done
  print -r -- "$edges"
} | /usr/bin/awk -F '\t' '
  $1=="skill" {skills[$2]=1; count++; next}
  $1=="resource" {resources[$2]=1; total++; next}
  NF==2 {edge[$1,++degree[$1]]=$2}
  function error(msg) {print msg > "/dev/stderr"; errors++}
  function walk(start,node,    i,child) {
    if (visited[start,node]) return
    visited[start,node]=1
    for (i=1;i<=degree[node];i++) {
      child=edge[node,i]
      if (child!="AGENTS.md") walk(start,child)
    }
  }
  function visit(node,chain,    i,dest) {
    if (active[node]) {error("Цикл: " chain node); return}
    if (done[node]) return
    active[node]=1
    for (i=1;i<=degree[node];i++) {
      dest=edge[node,i]
      if (dest!="AGENTS.md" && degree[dest]) visit(dest,chain node " -> ")
    }
    active[node]=0
    done[node]=1
  }
  END {
    root="AGENTS.md"
    entry=".agents/skills/onboarding/SKILL.md"
    walk(root,root)
    walk(entry,entry)
    for (s in skills) {
      if (!visited[root,s]) error("Недостижимо из AGENTS.md: " s)
      if (!visited[entry,s]) error("Недостижимо из onboarding: " s)
      visit(s,"")
    }
    for (r in resources) if (!visited[entry,r]) error("Недостижимый ресурс: " r)
    if (errors) exit 1
    printf "OK. Навыков: %d. Ресурсов: %d. Обе точки входа проверены. Циклов нет.\n", count,total
  }'
