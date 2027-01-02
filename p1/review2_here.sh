#!/bin/bash
# Runs the second review's trial scripts in containers, several at once.
# usage: review2_here.sh <before checkout> <after checkout> <output directory> [script…]
set -euo pipefail
before=$1; after=$2; mkdir -p "$3"; out=$(cd "$3" && pwd); shift 3
here=$(cd "$(dirname "$0")/trials/review2" && pwd)
[ $# -gt 0 ] || set -- $(cd "$here" && ls [0-9]*.sh)
printf '%s\n' "$@" | xargs -P 4 -n 1 sh -c '
  docker run --rm -v "$0":/b:ro -v "$1":/a:ro -v "$2":/t:ro -v ceedling-1395-bundle:/bundle -e BUNDLE_PATH=/bundle throwtheswitch/madsciencelab-plugins:1.2.2-dev bash -c "
    for v in a b; do mkdir -p /home/dev/\$v; tar -C /\$v --exclude=./tmp --exclude=./build --exclude=.git -cf - . | tar -C /home/dev/\$v -xf -; done
    cp -r /t /home/dev/t; mkdir /home/dev/w; cd /home/dev/b; bundle install --quiet >/dev/null 2>&1
    OLD=/home/dev/b NEW=/home/dev/a WORK=/home/dev/w timeout 500 bash /home/dev/t/$4" > "$3/${4%.sh}.txt" 2>&1 || echo "$4 gave $?"' "$before" "$after" "$here" "$out"
