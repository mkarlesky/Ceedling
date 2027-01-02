#!/bin/bash
# Runs entries.sh in the container on a checkout. usage: entries_here.sh <checkout> <out dir> [case names]
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); src=$1; mkdir -p "$2"; out=$(cd "$2" && pwd); shift 2; chmod 777 "$out"
docker run --rm -v "$src":/src:ro -v "$here":/p1:ro -v "$out":/out -v ceedling-1395-bundle:/bundle -e BUNDLE_PATH=/bundle throwtheswitch/madsciencelab-plugins:1.2.2-dev bash -c '
  mkdir -p /home/dev/ceedling && tar -C /src --exclude=./tmp --exclude=./build --exclude=.git -cf - . | tar -C /home/dev/ceedling -xf -
  cd /home/dev/ceedling && bundle install --quiet >/dev/null; export CEEDLING_ROOT=/home/dev/ceedling
  bash /p1/entries.sh /home/dev/work /out "$@"' _ "$@"
