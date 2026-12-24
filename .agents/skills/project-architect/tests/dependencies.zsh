#!/bin/zsh -f
set -eu
cd "${0:A:h:h}"
export T=$(mktemp -d)
T=${T:A}
trap 'rm -rf -- "$T"' EXIT
p="$T/Проект"
request=$T/request
reject() {
  if "$@" >"$T/log" 2>&1; then print -u2 "Unexpected success $*"; exit 1; fi
}
spec() {
  printf '{"goal":"G","test":"T","python":false,"skills":[{"name":"fetch","description":"D","steps":"S"}],"dependencies":{"system":%s}}\n' "$1" > "$request"
}
entry='{"name":"demo","command":"demo-tool","purpose":"Обработка видео","manager":"homebrew"}'
for bad in null '{}' "[$entry,$entry]" "[${entry/demo-tool/..\/evil}]" "[${entry/demo/-option}]" "[${entry/demo/python@3.13}]" "[${entry/homebrew/other}]" "[${entry/Обработка видео/ }]" ; do
  spec "$bad"
  reject zsh -f scripts/resume.zsh --new "$request" "$p"
  [[ ! -e $p ]] || exit 1
done
spec '[]'
zsh -f scripts/audit.zsh --required "$request" > "$T/list"
if grep dependencies.zsh "$T/list"; then exit 1; fi
spec "[$entry]"
zsh -f scripts/resume.zsh --new "$request" "$p"
doc=$p/.agents/skills/doctor
[[ -s $doc/scripts/dependencies.zsh && ! -e $doc/references/python.md ]]
printf '%s\n' --- 'name: fetch' 'description: Get data' --- 'Read data' > "$p/.agents/skills/fetch/SKILL.md"
reject zsh -f scripts/audit.zsh "$p"
grep DEPENDENCY_MISSING "$T/log"
[[ $(zsh -f scripts/inspect-project.zsh "$p") == partial ]]
zsh -f scripts/resume.zsh "$p"
s=$T/skills/environment/scripts
d=$T/skills/project-architect/assets/doctor/scripts
mkdir -p "$s" "$d" "$T/bin"
cp ../environment/scripts/system.zsh "$s/"
cp assets/doctor/scripts/dependencies.zsh "$d/"
sed "s|/opt/homebrew|$T|g;s|/usr/local|$T/alternate|g" ../environment/scripts/check.zsh > "$s/check.zsh"
export PATH="$T/bin:/usr/bin:/bin"
printf '#!/bin/zsh\nprint 0\n' > "$T/bin/sysctl"
cat > "$T/bin/brew" <<'MOCK'
#!/bin/zsh
case "$*" in
  --prefix) print "$T" ;;
  "list --formula") print "${INSTALLED:-}" ;;
  "install --formula demo")
    print installed >> "$T/actions"
    printf '#!/bin/zsh\ntouch "$T/executed"\n' > "$T/bin/demo-tool"
    chmod +x "$T/bin/demo-tool" ;;
  *) exit 2 ;;
esac
MOCK
chmod +x "$T/bin/"*
reject zsh -f "$s/system.zsh" "$request" demo
reject zsh -f "$s/system.zsh" --approved "$request" unknown
export INSTALLED=demo
reject zsh -f "$s/system.zsh" --approved "$request" demo
grep dependency_path "$T/log"
unset INSTALLED
[[ ! -e $T/actions ]]
repeat 2 zsh -f "$s/system.zsh" --approved "$request" demo
[[ $(<"$T/actions") == installed ]]
zsh -f scripts/audit.zsh "$p"
mv "$p" "$T/moved"
cd /
check=$T/moved/.agents/skills/doctor/scripts/check.zsh
zsh -f "$check"
[[ ! -e $T/executed ]]
unlink "$T/bin/demo-tool"
reject zsh -f "$check"
grep DEPENDENCY_MISSING "$T/log"
