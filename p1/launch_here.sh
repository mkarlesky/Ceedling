#!/bin/bash
# The review's launcher scripts (c3 links, c4 `~name`, c5 a backslash in the root) on two checkouts, in the container.
# usage: launch_here.sh <base checkout> <changed checkout>
here=$(cd "$(dirname "$0")" && pwd)
docker run --rm --user root -v "$1":/b:ro -v "$2":/c:ro -v "$here/trials/review/trial/review":/t:ro -v ceedling-1395-bundle:/bundle -e BUNDLE_PATH=/bundle throwtheswitch/madsciencelab-plugins:1.2.2-dev bash -c '
  for v in b c; do mkdir -p /w/$v; tar -C /$v --exclude=./tmp --exclude=./build --exclude=.git -cf - . | tar -C /w/$v -xf -; done
  useradd -m rvbob 2>/dev/null || adduser -D rvbob; cp -r /t /w/t
  for v in b c; do echo "######## $v"; cd /w/$v; for s in "c3.sh" "c4.sh rvbob" "c5.sh"; do echo "#### $s"; CED=/w/$v BASE=/w/$v bash /w/t/$s 2>&1; done; done'
