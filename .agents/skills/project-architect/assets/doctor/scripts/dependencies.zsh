#!/bin/zsh -f
# Read data only. Never run commands supplied by the project.
set -eu
fail() { print -ru2 -- "DEPENDENCY_INVALID $*"; exit 2; }
mode=${1:---check}
spec=${2:-${0:A:h:h:h:h:h}/spec.json}
get() { /usr/bin/plutil -extract "$1" raw -expect "$2" "$spec" 2>/dev/null || fail "$1"; }
[[ $(get dependencies dictionary) == system ]] || fail dependencies
count=$(get dependencies.system array)
typeset -A seen tools
missing=0
for ((i=0;i<count;i++)); do
  key=dependencies.system.$i
  fields=$(get "$key" dictionary)
  for field in "${(@f)fields}"; do
    case $field in name|manager|purpose|command) ;; *) fail "$key.$field" ;; esac
  done
  name=$(get "$key.name" string)
  purpose=$(get "$key.purpose" string)
  [[ $(get "$key.manager" string) == homebrew && -n ${purpose//[[:space:]]/} ]] || fail "$key"
  tool=$name
  if /usr/bin/plutil -type "$key.command" "$spec" >/dev/null 2>&1; then
    tool=$(get "$key.command" string)
  fi
  [[ $name =~ '^[a-z0-9][a-z0-9+@._-]*$' && $tool =~ '^[A-Za-z0-9][A-Za-z0-9+._-]*$' ]] || fail "$key"
  case $name in python|python[0-9]*|python@*|uv) fail "Use python=true for $name" ;; esac
  [[ -z ${seen[$name]-} && -z ${tools[$tool]-} ]] || fail "duplicate $name / $tool"
  seen[$name]=$tool
  tools[$tool]=1
  if [[ $mode == --check ]] && ! whence -p "$tool" >/dev/null; then
    print -ru2 -- "DEPENDENCY_MISSING $name ($tool) — $purpose"
    missing=1
  fi
done
case $mode in
  --count) print "$count" ;;
  --lookup) [[ -n ${3:-} && -n ${seen[$3]-} ]] || fail 'unknown formula'; print -r -- "${seen[$3]}" ;;
  --check) exit "$missing" ;;
  *) fail "$mode" ;;
esac
