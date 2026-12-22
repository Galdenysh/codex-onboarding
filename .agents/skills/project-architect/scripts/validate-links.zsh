#!/bin/zsh -f
set -eu
root=${1:-.}
root=${root:A}
skills=$root/.agents/skills
[[ -d $skills && -f $root/AGENTS.md ]] || { print -u2 "Нет структуры проекта: $root"; exit 2; }
fail() { print -ru2 -- "$doc: $1"; exit 1; }
for doc in "$root/AGENTS.md" "$skills"/*/SKILL.md(N) "$skills"/*/{references,examples}/**/*.md(N); do
  [[ ${doc:A} == "$root"/* ]] || fail "Документ вне проекта"
  links=$(/usr/bin/awk '
    /^ *```/ { code=!code; next }
    !code {
      gsub(/`[^`]*`/, "")
      while (match($0, /\[[^]]*\]\([^)]*\)/)) {
        s=substr($0,RSTART,RLENGTH-1)
        $0=substr($0,RSTART+RLENGTH)
        sub(/^.*\]\(/,"",s)
        print s
      }
    }' "$doc")
  targets=()
  for link in "${(@f)links}"; do
    [[ -z $link || $link == https://* || $link == http://* || $link == '#'* ]] && continue
    rel=${link%%\#*}
    [[ $rel != /* && $rel != *:* && $rel != *%* && $rel != *[[:space:]]* ]] || fail "Нужен относительный путь: $link"
    target=$doc:h/$rel
    [[ -e $target && ${target:A} == "$root"/* ]] || fail "Цель отсутствует или вне проекта: $link"
    targets+=("${target:A}")
    if [[ ${2:-} == --edges ]]; then
      printf "%s\t%s\n" "${doc#"$root"/}" "${${target:A}#"$root"/}"
    fi
  done
  if [[ $doc:t == SKILL.md ]]; then
    for ref in "$doc:h"/references/**/*.md(N); do
      (( ${targets[(Ie)$ref]} )) || fail "Нет прямой ссылки на $ref"
    done
  fi
done
