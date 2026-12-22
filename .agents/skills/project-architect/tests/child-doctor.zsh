#!/bin/zsh -f
set -eu
cd "${0:A:h:h:h:h:h}"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
mkdir -p "$tmp/.agents/skills"
cp -R .agents/skills/project-architect/assets/doctor "$tmp/.agents/skills/"
for file in AGENTS.md STATUS.md acceptance.md spec.json; do
  print sample > "$tmp/$file"
done
check=$tmp/.agents/skills/doctor/scripts/check.zsh
zsh -f "$check"
mv "$tmp/spec.json" "$tmp/saved"
if zsh -f "$check" 2>"$tmp/log"; then exit 1; fi
grep -q spec.json "$tmp/log"
mv "$tmp/saved" "$tmp/spec.json"
zsh -f "$check"
print OK
