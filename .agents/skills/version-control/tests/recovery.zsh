#!/bin/zsh -f
set -eu
umask 077
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
mkdir "$tmp"/{project,backup}
cd "$tmp/project"
git init -q
git config --local user.name 'Onboarding Test'
git config --local user.email 'test@example.invalid'
print 'print -r -- ready' > run.zsh
print 'baseline' > notes.md
[[ $(zsh -f run.zsh) == ready ]]
git add -- run.zsh notes.md
git commit -qm 'Сохранить проверенную версию'
verified=$(git rev-parse HEAD)
git tag "verified/$verified" "$verified"

print 'print -r -- broken' > run.zsh
print 'Изменение в индексе' > notes.md
git add -- notes.md
print 'Новый файл пользователя' > draft.txt
git diff --name-status "$verified" -- run.zsh > "$tmp/preview"
grep -q $'^M\trun.zsh$' "$tmp/preview"
confirm_restore() { [[ $1 == 'Восстанови run.zsh' ]]; }
confirm_restore 'Восстанови run.zsh'
cp -p -- run.zsh draft.txt "$tmp/backup/"
cmp run.zsh "$tmp/backup/run.zsh"
cmp draft.txt "$tmp/backup/draft.txt"

git restore --source="refs/tags/verified/$verified" --worktree -- run.zsh
[[ $(zsh -f run.zsh) == ready ]]
cmp draft.txt "$tmp/backup/draft.txt"
[[ $(git diff --cached --name-only) == notes.md ]]
[[ $(git rev-parse HEAD) == "$verified" ]]

# Simulate a later confirmed return to the saved edits.
cp -p -- "$tmp/backup/run.zsh" run.zsh
cmp run.zsh "$tmp/backup/run.zsh"
cmp draft.txt "$tmp/backup/draft.txt"
[[ $(git diff --cached --name-only) == notes.md ]]
print 'OK: восстановление выбранного файла, приёмка и возврат к сохранённым правкам'
