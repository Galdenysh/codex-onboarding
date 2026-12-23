#!/bin/zsh -f
set -eu
cd "${0:A:h:h}"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
p="$tmp/Счётчик"
arch=../project-architect/scripts
export GIT_AUTHOR_NAME=Test GIT_AUTHOR_EMAIL=test@example.invalid
export GIT_COMMITTER_NAME=Test GIT_COMMITTER_EMAIL=test@example.invalid
cat > "$tmp/spec" <<'JSON'
{"goal":"Количество отзывов","test":"R1 Четыре отзыва дают 4\nR2 Повторить","python":false,
"skills":[{"name":"count","description":"Считать отзывы","input":"Отзывы","steps":"stdin=number","output":"Количество","check":"R1 Сверить итог\nR2 Повторить","rerun":"Повторить"}],
"integrations":[{"service":"Test Drive","task":"Read","decision":"confirmed","method":"connector","access":"read","approvedAccess":"read","skills":["count"]}]}
JSON
zsh -f "$arch/resume.zsh" --new "$tmp/spec" "$p"
doc=$p/.agents/skills/count/SKILL.md
mkdir "$p/output"
print 'правка' > "$p/output/user"
cp "$p/output/user" "$tmp/user"
cat > "$p/run.zsh" <<'ZSH'
awk 'BEGIN {RS=""} END {print NR}'
ZSH
printf 'a\n\nb\n\nc\n\nd\n' > "$tmp/input"
# Разрешены только два заранее известных действия тестовой инструкции.
run_skill() {
  case $(grep '^stdin=' "$doc") in
    stdin=number) echo 4 ;;
    stdin=text) cat "$tmp/input" ;;
    *) exit 1 ;;
  esac | zsh -f "$p/run.zsh"
}
finish() { zsh -f scripts/finish.zsh "$p" "$tmp/results" --local output; }
[[ $(run_skill) == 1 ]]
echo "CHECK count | R1 four paragraphs | 4 | $(run_skill)" > "$tmp/results"
if finish 2>"$tmp/log"; then exit 1; fi
grep -q CHECK_FAILED "$tmp/log"
reject() {
  if zsh -f "$arch/audit.zsh" "$p" 2>"$tmp/log"; then exit 1; fi
  grep -q "$1" "$tmp/log"
  grep -q 'AUDIT_FAILED.*audit.zsh' "$tmp/log"
}
sed -i '' s/stdin=number/stdin=text/ "$doc"
reject SPEC_DRIFT
sed -i '' s/stdin=number/stdin=text/ "$p/spec.json"
[[ $(run_skill) == 4 ]]
mv "$doc" "$tmp/saved"
reject 'SKILL.md'
zsh -f "$arch/resume.zsh" "$p"
cmp "$doc" "$tmp/saved"
echo '[missing](missing.zsh)' >> "$doc"
reject missing.zsh
cp "$tmp/saved" "$doc"
echo '# /.codex/plugins/cache/old' >> "$p/run.zsh"
reject EXTERNAL_PATH
sed -i '' '$d' "$p/run.zsh"
sed -i '' 's/"access":"read"/"access":"write"/' "$p/spec.json"
reject ACCESS_CHANGED
sed -i '' 's/"access":"write"/"access":"read"/' "$p/spec.json"
echo "CHECK count | R1 synthetic paragraphs | 4 | $(run_skill)" > "$tmp/results"
if zsh -f scripts/evidence.zsh "$p" "$tmp/results" 2>"$tmp/log"; then exit 1; fi
grep -q CHECK_FAILED "$tmp/log"
echo "CHECK count | R2 repeat | 4 | $(run_skill)" >> "$tmp/results"
for n in 1 2; do
  if finish 2>"$tmp/log"; then exit 1; fi
  grep -q ACCESS_UNVERIFIED "$tmp/log"
done
[[ $(grep -c 'synthetic paragraphs' "$p/STATUS.md") == 1 ]]
[[ -z $(git -C "$p" tag) && -z $(git -C "$p" ls-files) ]]
echo 'ACCESS | Test Drive | connector | read | confirmed | fixture only' >> "$tmp/results"
finish
[[ $(git -C "$p" tag -l 'verified/*' | wc -l) -eq 1 ]]
cmp "$tmp/user" "$p/output/user"
