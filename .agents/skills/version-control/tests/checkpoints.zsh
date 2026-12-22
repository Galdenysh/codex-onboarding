#!/bin/zsh -f
set -eu
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
git init -q
git config --local user.name 'Onboarding Test'
git config --local user.email 'test@example.invalid'
mkdir input
print '/input/' > .gitignore
print 'synthetic input' > input/source.txt
print 'print -r -- ready' > run.zsh
accept_project() { [[ $(zsh -f run.zsh) == ready ]]; }

accept_project
git add -- .gitignore run.zsh
git commit -qm 'Сохранить первую рабочую версию'
verified=$(git rev-parse HEAD)
git tag "verified/$verified" "$verified"
[[ $(git rev-parse "refs/tags/verified/$verified") == "$verified" ]]

print 'print -r -- pending' > run.zsh
git add -- run.zsh
git commit -qm 'Сохранить текущие изменения перед доработкой'
checkpoint=$(git rev-parse HEAD)
[[ $(git rev-parse "$checkpoint^") == "$verified" ]]
if accept_project; then exit 1; fi
[[ $(git tag --list 'verified/*') == "verified/$verified" ]]
[[ $(git show "${checkpoint}:run.zsh") == 'print -r -- pending' ]]
[[ $(git show "${verified}:run.zsh") == 'print -r -- ready' ]]
[[ -z $(git log --all --format=%H -- input/source.txt) ]]
print 'OK: проверенная версия и контрольная точка сохранены отдельно'
