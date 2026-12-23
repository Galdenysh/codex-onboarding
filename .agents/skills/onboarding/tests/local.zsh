#!/bin/zsh -f
set -eu
cd "${0:A:h:h}"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
p="$tmp/С пробелом"
create() { zsh -f scripts/local.zsh "$p" example_task "Цель: user's test" 'Проверить повторный запуск'; }
if create <<< 'if;'; then exit 1; fi
[[ ! -e $p ]]
create <<'ZSH'
set -eu
out=${0:A:h}/output
mkdir -p "$out"
[[ -e $out/result ]] || echo ok > "$out/result"
ZSH
[[ -f $p/.agents/skills/example-task/SKILL.md ]]
[[ ! -e $p/output && ! -e $p/.git ]]
cp "$p/run.zsh" "$tmp/original"
if create <<< 'echo replacement'; then exit 1; fi
cmp "$p/run.zsh" "$tmp/original"
zsh -f "$p/run.zsh"
[[ $(<"$p/output/result") == ok ]]
echo edit > "$p/output/result"
(cd / && zsh -f "$p/run.zsh")
[[ $(<"$p/output/result") == edit ]]
export GIT_AUTHOR_NAME=Test GIT_AUTHOR_EMAIL=test@example.invalid
export GIT_COMMITTER_NAME=Test GIT_COMMITTER_EMAIL=test@example.invalid
finish() { zsh -f scripts/finish.zsh "$p" - --local output; }
if finish <<< 'итоги запуска, повторения и сверки'; then exit 1; fi
finish <<< 'CHECK example-task | повтор | edit | edit
Сохранена правка в копии после повторного запуска.'
v=$(git -C "$p" rev-parse HEAD^)
[[ $(git -C "$p" rev-parse "refs/tags/verified/$v") == "$v" ]]
[[ -z $(git -C "$p" ls-tree -r "$v" -- output) ]]
git -C "$p" show "${v}:run.zsh" | cmp "$tmp/original" -
git -C "$p" show "${v}:STATUS.md" | grep -q 'Сохранена правка'
if finish <<< 'повтор'; then exit 1; fi
[[ -z $(git -C "$p" status --porcelain) ]]
