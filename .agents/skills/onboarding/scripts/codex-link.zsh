#!/bin/zsh -f
set -eu

if [[ $# != 1 || $1 != /* || ! -d $1 ]]; then
  print -ru2 -- "Укажите абсолютный путь к существующей папке проекта"
  exit 2
fi

LC_ALL=C /usr/bin/perl -C0 -e '
  my ($path) = @ARGV;
  $path =~ s/([^A-Za-z0-9._~-])/sprintf("%%%02X", ord($1))/ge;
  print "codex://threads/new?path=$path\n";
' -- "$1"
