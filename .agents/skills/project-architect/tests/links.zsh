#!/bin/zsh -f
set -eu
cd "${0:A:h:h:h:h:h}"
validator=.agents/skills/project-architect/scripts/validate-links.zsh
zsh -f "$validator" .
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
root=$tmp/'Новый проект'
skill=$root/.agents/skills/doctor
mkdir -p "$skill"
assets=.agents/skills/project-architect/assets
cp -R "$assets/doctor/." "$skill/"
cp "$assets/AGENTS.md.in" "$root/AGENTS.md"
touch "$root"/{spec.json,STATUS.md,acceptance.md}
sed 's|^\$checks$|[python](references/python.md) [mcp](references/mcp.md) [googleSheets](references/googleSheets.md)|' "$skill/SKILL.md.in" > "$skill/SKILL.md"
check_links() { zsh -f "$validator" "$root"; }
reject_link() {
  if check_links 2>"$tmp/error"; then print -u2 "Пропущена ошибка $1"; exit 1; fi
  grep -F "$1" "$tmp/error"
}
check_links
touch "$skill/references/new.md"
reject_link new.md
print '[новый](references/new.md)' >> "$skill/SKILL.md"
check_links
mv "$skill/references/new.md" "$tmp/external"
reject_link new.md
ln -s "$tmp/external" "$skill/references/new.md"
reject_link new.md
mv "$skill/references/new.md" "$tmp/link"
mv "$tmp/external" "$skill/references/new.md"
check_links
print '[абсолютный](/etc/hosts)' >> "$root/AGENTS.md"
reject_link /etc/hosts
print OK
