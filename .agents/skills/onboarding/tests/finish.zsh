#!/bin/zsh -f
set -eu
cd "${0:A:h:h}"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
root=$tmp/parent/'Мой проект'
arch=../project-architect/scripts
echo '{"goal":"G","test":"T","python":false,"skills":[{"name":"local","description":"D","steps":"S"}]}' > "$tmp/spec"
zsh -f "$arch/resume.zsh" --new "$tmp/spec" "$root"
zsh -f ../version-control/scripts/prepare-repository.zsh "$root"
echo правка >> "$root/STATUS.md"
zsh -f "$arch/resume.zsh" "$root"
grep -q правка "$root/STATUS.md"
git -C "$root" add -- STATUS.md
if zsh -f "$arch/resume.zsh" "$root"; then exit 1; fi
git -C "$root" show :STATUS.md | grep -q правка
git -C "$root" update-index --force-remove -- STATUS.md
mkdir -p "$root/.agents/skills/local"
printf '%s\n' --- 'name: local' 'description: D' --- S > "$root/.agents/skills/local/SKILL.md"
zsh -f ../version-control/scripts/prepare-repository.zsh "$root"
git -C "$root" config user.name Test
git -C "$root" config user.email test@example.invalid
mkdir "$root/output"
echo report > "$root/output/report.tsv"
echo 'Отчёт сверен с входом.' > "$tmp/checks"
printf '%s\n' '/run.zsh' '/.agents/skills/local/' >> "$root/.gitignore"
echo 'echo test' > "$root/run.zsh"
git -C "$root" add -- .agents AGENTS.md acceptance.md STATUS.md spec.json .gitignore
finish() { zsh -f scripts/finish.zsh "$root" "$tmp/checks" --entry run.zsh output; }
if finish; then exit 1; fi
sed -i '' '/local/d' "$root/.gitignore"
git -C "$root" add -- .gitignore .agents/skills/local/SKILL.md
if finish; then exit 1; fi
sed -i '' '/run.zsh/d' "$root/.gitignore"
git -C "$root" add -- .gitignore run.zsh
echo private > "$root/личное"
if finish; then exit 1; fi
mv "$root/личное" "$tmp/"
echo edit >> "$root/acceptance.md"
if finish; then exit 1; fi
git -C "$root" add -- acceptance.md
cp "$root/STATUS.md" "$tmp/before"
if zsh -f scripts/finish.zsh "$root" "$tmp/checks" --entry run.zsh missing; then exit 1; fi
cmp "$root/STATUS.md" "$tmp/before"
finish
version=$(git -C "$root" rev-parse HEAD^)
[[ $(git -C "$root" rev-parse "refs/tags/verified/$version") == "$version" ]]
git -C "$root" show "$version:STATUS.md" | grep -F 'Отчёт сверен'
grep -F "$version" "$root/STATUS.md"
[[ -z $(git -C "$root" status --porcelain) ]]
[[ -z $(git -C "$root" ls-tree -r "$version" -- output) ]]
