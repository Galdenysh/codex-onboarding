#!/bin/zsh -f
set -eu
cd "${0:A:h:h:h:h:h}"
export T=$(mktemp -d)
T=${T:A}
trap 'rm -rf -- "$T"' EXIT
base=$T/.agents/skills
mkdir -p "$base/environment/scripts" "$base/doctor/scripts" "$T/bin" "$T/other" "$T/Cellar/uv/1"
cp .agents/skills/doctor/scripts/diagnose.zsh "$base/doctor/scripts/"
cp .agents/skills/environment/scripts/install.zsh "$base/environment/scripts/"
sed "s|/opt/homebrew|$T|g;s|/usr/local|$T/alternate|g" .agents/skills/environment/scripts/check.zsh > "$base/environment/scripts/check.zsh"
cd "$T"
export PATH="$T/bin:/usr/bin:/bin"
echo '#!/bin/zsh
[[ $1 == -s ]] && print Darwin || print arm64' > bin/uname
echo '#!/bin/zsh
print ${ROSETTA:-0}' > bin/sysctl
echo '#!/bin/zsh
exit 0' > bin/xcode-select
chmod +x bin/*
: > actions
expect_result() {
  local expected=$1 result=0
  shift
  "$@" >log 2>&1 || result=$?
  if [[ $expected == ok ]]; then
    (( result == 0 )) || { cat log; exit 1; }
  elif (( result != 2 )) || ! grep -Fq "[$expected]" log; then
    print "Ожидалось $expected"; cat log; exit 1
  fi
  print "OK $expected $*"
}
expect_result brew_missing zsh -f "$base/environment/scripts/install.zsh"
ROSETTA=1 expect_result rosetta zsh -f "$base/environment/scripts/check.zsh"
cat > bin/brew <<'SH'
#!/bin/zsh
case "$*" in
 --prefix) print "$T" ;;
 'list --formula')
   if [[ -e broken ]]; then print -u2 "lock denied"; exit 1; fi
   print libuv
   if [[ -e bin/uv ]]; then print uv; fi ;;
 'install uv')
   print brew >>attempts
   [[ ! -e fail_brew_install ]] || exit 1
   ln -s "$T/Cellar/uv/1/uv" bin/uv
   print brew >>actions ;;
 *) exit 99 ;;
esac
SH
chmod +x bin/brew
cp bin/brew other/brew
PATH="$T/other:$PATH" expect_result brew_path zsh -f "$base/environment/scripts/install.zsh"
touch broken
expect_result brew_error zsh -f "$base/environment/scripts/install.zsh"
grep -q 'lock denied' log
mv broken resolved
expect_result uv_missing zsh -f "$base/environment/scripts/check.zsh"
expect_result uv_missing zsh -f "$base/doctor/scripts/diagnose.zsh"
grep -q 'Архитектура' log
cp bin/brew other/uv
mv other/brew other/unused
PATH="$T/other:$PATH" expect_result uv_other zsh -f "$base/environment/scripts/install.zsh"
[[ ! -s actions ]]
cat > Cellar/uv/1/uv <<'SH'
#!/bin/zsh
case "$*" in
 --version) print uv ;;
 'python list 3.13 --only-installed --managed-python --no-python-downloads')
    if [[ -e python_broken ]]; then exit 1; fi
    if [[ -e ready ]]; then print cpython-3.13; fi ;;
 'python install 3.13')
    print python >>attempts
    [[ ! -e fail_python_install ]] || exit 1
    touch ready
    print python >>actions ;;
 'python find --managed-python --no-python-downloads --no-project 3.13') print "$T/bin/mock-python" ;;
 *) exit 99 ;;
esac
SH
echo '#!/bin/zsh
[[ $1 == -I && $2 == -c ]]' > bin/mock-python
chmod +x Cellar/uv/1/uv bin/mock-python
touch fail_brew_install
expect_result uv_install zsh -f "$base/environment/scripts/install.zsh"
[[ $(<attempts) == brew && ! -s actions && ! -e bin/uv ]]
rm fail_brew_install
touch fail_python_install
expect_result python_install zsh -f "$base/environment/scripts/install.zsh"
[[ $(<attempts) == $'brew\nbrew\npython' && $(<actions) == brew && -L bin/uv && ! -e ready ]]
rm fail_python_install
expect_result ok zsh -f "$base/environment/scripts/install.zsh"
expect_result ok zsh -f "$base/environment/scripts/install.zsh"
expect_result ok zsh -f "$base/environment/scripts/check.zsh"
PATH="$T/other:$PATH" expect_result uv_path zsh -f "$base/environment/scripts/install.zsh"
mv ready saved
expect_result python_missing zsh -f "$base/environment/scripts/check.zsh"
touch python_broken
expect_result python_error zsh -f "$base/environment/scripts/install.zsh"
[[ $(<actions) == $'brew\npython' ]]
[[ $(<attempts) == $'brew\nbrew\npython\npython' ]]
print "Установка каждого компонента выполнена ровно один раз"
