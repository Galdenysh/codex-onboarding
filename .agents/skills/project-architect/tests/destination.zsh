#!/bin/zsh -f
set -eu
script=${0:A:h:h:h:h:h}/.agents/skills/project-architect/scripts/destination.zsh
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export HOME=$tmp
run_check() { zsh -f "$script" "$@"; }
reject() { if run_check "$@"; then print -u2 "Unexpected success: $*"; exit 1; fi; }
mkdir -p "$tmp/Documents" "$tmp/My Projects" "$tmp/repo/.git"
[[ $(run_check demo) == ${tmp:A}/Documents/Projects/demo ]]
[[ ! -e $tmp/Documents/Projects ]]
mkdir "$tmp/Projects"
[[ $(run_check demo) == ${tmp:A}/Projects/demo ]]
[[ $(run_check demo "$tmp/My Projects") == "${tmp:A}/My Projects/demo" ]]
run_check --check "$tmp/Мой проект"
reject ../escape
reject --check "$tmp/Projects"
reject --check "$tmp/repo/new"
reject --check "${script:h}/new"
ln -s "${script:h}" "$tmp/link"
reject demo "$tmp/link"
print "OK"
