#!/bin/zsh -f
set -eu
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
tmp=${tmp:A}
parent=$tmp/parent
nested=$parent/nested
project=$tmp/'Дочерний проект'
mkdir -p "$nested" "$project"/{input,output,.venv,.codex,private}
git init -q "$parent"
[[ $(git -C "$nested" rev-parse --show-toplevel) == "$parent" ]]
[[ ! -e $nested/.git ]]
if git -C "$project" rev-parse --show-toplevel >/dev/null 2>&1; then
  print -ru2 "Тестовой папкой уже управляет Git"
  exit 1
fi
prepare=${0:A:h:h}/scripts/prepare-repository.zsh
touch "$nested"/{spec.json,AGENTS.md} "$project"/{spec.json,AGENTS.md}
if zsh -f "$prepare" "$nested"; then exit 1; fi
[[ ! -e $nested/.git ]]
zsh -f "$prepare" "$project"
zsh -f "$prepare" "$project"
[[ $(git -C "$project" rev-parse --show-toplevel) == "$project" ]]

cd "$project"
printf '%s\n' '/input/' '/output/' '/.venv/' '/.codex/' '/private/' '/.env*' > .gitignore
printf 'project\n' > AGENTS.md
printf 'test data\n' > uv.lock
excluded=(input/original.txt output/report.txt .venv/config .codex/local.toml private/contact.txt .env)
for file in "${excluded[@]}"; do
  print 'synthetic fixture' > "$file"
  git check-ignore -q -- "$file"
done
git add -- .gitignore AGENTS.md uv.lock
[[ $(git diff --cached --name-only) == $'.gitignore\nAGENTS.md\nuv.lock' ]]
git -c user.name='Onboarding Test' -c user.email='test@example.invalid' commit -qm 'Test checkpoint'
saved=$(git rev-parse HEAD)
zsh -f "$prepare" "$project"
[[ $(git rev-parse HEAD) == "$saved" ]]
# Ignore rules do not protect paths that were tracked earlier.
printf 'old input\n' > input/legacy.txt
git add -f -- input/legacy.txt
[[ $(git ls-files -ci --exclude-standard) == input/legacy.txt ]]
[[ $(git rev-parse HEAD) == "$saved" ]]
[[ $(git diff --cached --name-only) == input/legacy.txt ]]
print 'OK Git boundaries, exclusions, staged paths and existing history'
