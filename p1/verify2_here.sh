#!/bin/bash
# Runs the second verification's trial scripts in containers, several at once.
# usage: verify2_here.sh <before checkout> <after checkout> <output directory> [script…]
set -euo pipefail
before=$1; after=$2; mkdir -p "$3"; out=$(cd "$3" && pwd); shift 3
here=$(cd "$(dirname "$0")/trials" && pwd)
[ $# -gt 0 ] || set -- $(cd "$here/verify2" && ls [0-9]*.sh [0-9]*.rb)
printf '%s\n' "$@" | xargs -P 4 -n 1 sh -c '
  docker run --rm -v "$0":/b:ro -v "$1":/a:ro -v "$2":/t:ro -v ceedling-1395-bundle:/bundle -e BUNDLE_PATH=/bundle throwtheswitch/madsciencelab-plugins:1.2.2-dev bash -c "
    for v in a b; do mkdir -p /home/dev/\$v; tar -C /\$v --exclude=./tmp --exclude=./build --exclude=.git -cf - . | tar -C /home/dev/\$v -xf -; done
    cp -r /t /home/dev/t; mkdir /home/dev/w; cd /home/dev/b; bundle install --quiet >/dev/null 2>&1
    case $4 in *.rb) run=ruby;; *) run=bash;; esac
    OLD=/home/dev/b NEW=/home/dev/a WORK=/home/dev/w timeout 500 \$run /home/dev/t/verify2/$4" > "$3/${4%.*}.txt" 2>&1 || echo "$4 gave $?"' "$before" "$after" "$here" "$out"
