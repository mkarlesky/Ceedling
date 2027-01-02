#!/bin/bash
# Runs the verify session's trial scripts in the container against the base, P1a and P1b. Name each script with its directory, as verify/v1.rb.
# usage: review_here.sh <base checkout> <P1a checkout> <P1b checkout> <out directory> <script.rb>…
set -euo pipefail
b=$1; a=$2; c=$3; out=$4; shift 4; mkdir -p "$out"; here=$(cd "$(dirname "$0")" && pwd)
docker run --rm -v "$b":/b:ro -v "$a":/a:ro -v "$c":/c:ro -v "$here/trials/verify":/t:ro -v "$(cd "$out" && pwd)":/out -v ceedling-1395-bundle:/bundle -e BUNDLE_PATH=/bundle throwtheswitch/madsciencelab-plugins:1.2.2-dev bash -c '
  for v in a b c; do mkdir -p /home/dev/$v; tar -C /$v --exclude=./tmp --exclude=./build --exclude=.git -cf - . | tar -C /home/dev/$v -xf -; done
  cp -r /t/trial /home/dev/trial; cd /home/dev/a && bundle install --quiet >/dev/null; cd /home/dev
  export BASE=/home/dev/b PATHS=/home/dev/a COLL=/home/dev/c
  for s in "$@"; do (ruby trial/$s > /out/$(basename ${s%.rb}).txt 2>&1; echo "$s done") & done; wait' _ "$@"
