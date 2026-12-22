#!/bin/zsh -f
set -eu
here=${0:A:h:h}/scripts
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
spec=$tmp/request.json
p=$tmp/'Новый проект'
item='{"name":"local","description":"D","steps":"S"}'
good='{"goal":"G","test":"T","python":false,"skills":['$item']}'
reject() {
  print -r -- "$2" > "$spec"
  if zsh -f "$here/resume.zsh" --new "$spec" "$p" >"$tmp/log" 2>&1; then
    print -u2 "Принято ошибочное ТЗ: $2"; exit 1
  fi
  grep -Fq "$1" "$tmp/log" || { cat "$tmp/log"; exit 1; }
  [[ ! -e $p ]] || exit 1
}
reject spec.json '{bad'
reject spec.json '[]'
for pair in 'goal|""' 'goal|false' 'test|[]' 'test|"  "' 'python|1' 'python|"false"' 'skills|{}' 'skills|[]' 'skills|[null]'; do
  key=${pair%%|*}
  value=${pair#*|}
  case $key in
    goal) reject goal "${good/\"G\"/$value}" ;;
    test) reject test "${good/\"T\"/$value}" ;;
    python) reject python "${good/false/$value}" ;;
    skills) reject skills "${good%%\[*}$value}" ;;
  esac
done
reject extra "${good%\}},\"extra\":1}"
reject skills.0.name "${good/local/doctor}"
reject skills.0.description "${good/\"D\"/false}"
reject skills.0.steps "${good/\"S\"/null}"
reject skills.1.name "${good%\]*},$item]}"
for pair in 'mсp|[]' 'mcp|null' 'mcp|{}' 'mcp|[false]' 'mcp|["unknown"]'; do
  key=${pair%%|*}
  value=${pair#*|}
  reject "skills.0.$key" "${good%\}\]*},\"$key\":$value}]}"
done
mkdir "$p"
if zsh -f "$here/resume.zsh" --new "$spec" "$p" >/dev/null 2>&1; then exit 1; fi
[[ -z $(ls -A "$p") ]]
print -r -- "$good" > "$spec"
zsh -f "$here/resume.zsh" --new "$spec" "$p" >/dev/null
cmp "$spec" "$p/spec.json"
print -r -- "${good/local/other}" > "$spec"
if zsh -f "$here/resume.zsh" --new "$spec" "$p" >/dev/null 2>&1; then exit 1; fi
[[ $(<"$p/spec.json") == "$good" ]]
echo OK
