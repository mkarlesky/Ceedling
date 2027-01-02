#!/bin/bash
# Runs one of timing's trial scripts in the container, comparing two checkouts.
# usage: trial_here.sh <trials dir> <before checkout> <after checkout> <output file> <script.rb> [arguments]
set -euo pipefail
trials=$(cd "$1" && pwd); before=$2; after=$3; out=$4; shift 4
docker run --rm -v "$before":/b:ro -v "$after":/a:ro -v "$trials":/t:ro -v ceedling-1395-bundle:/bundle -e BUNDLE_PATH=/bundle -e PLANT -e ONLY -e TASKS -e CEEDLING_P1_AS_IS throwtheswitch/madsciencelab-plugins:1.2.2-dev bash -c '
  for v in a b; do mkdir -p /home/dev/$v; tar -C /$v --exclude=./tmp --exclude=./build --exclude=.git -cf - . | tar -C /home/dev/$v -xf -; done
  cp -r /t/trial /home/dev/trial; cd /home/dev/a && bundle install --quiet >/dev/null
  cd /home/dev; export BASE=/home/dev/b PROTO=/home/dev/a; s=$1; shift; time ruby trial/$s "$@"' _ "$@" > "$out" 2>&1
