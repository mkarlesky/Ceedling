#!/bin/bash
# verify's random projects on three checkouts, eight shares side by side. usage: random_here.sh <base> <P1a> <P1b> <from> <to> <out dir>
b=$1 a=$2 c=$3 from=$4 to=$5; mkdir -p "$6"; out=$(cd "$6" && pwd); here=$(cd "$(dirname "$0")" && pwd)
docker run --rm -e FROM0="$from" -e TO0="$to" -v "$b":/b:ro -v "$a":/a:ro -v "$c":/c:ro -v "$here/trials/verify":/t:ro -v "$out":/out -v ceedling-1395-bundle:/bundle -e BUNDLE_PATH=/bundle throwtheswitch/madsciencelab-plugins:1.2.2-dev bash -c '
  for v in a b c; do mkdir -p /home/dev/$v; tar -C /$v --exclude=./tmp --exclude=./build --exclude=.git -cf - . | tar -C /home/dev/$v -xf -; done
  cp -r /t/trial /home/dev/trial; cd /home/dev/a && bundle install --quiet >/dev/null; cd /home/dev
  export BASE=/home/dev/b PATHS=/home/dev/a COLL=/home/dev/c; step=$(( (TO0 - FROM0 + 8) / 8 ))
  for i in 0 1 2 3 4 5 6 7; do f=$((FROM0 + i * step)); t=$((f + step - 1)); [ $t -gt $TO0 ] && t=$TO0; (FROM=$f TO=$t OUT=/out/r$i.jsonl ruby trial/verify/gen.rb > /out/r$i.log 2>&1) & done; wait'
