#!/bin/bash
# The intake session's symlink projects, on today's code and on its prototype with each key. usage: links_here.sh <before checkout> <prototype checkout> <out file>
docker run --rm -v "$1":/b:ro -v "$2":/a:ro -v ceedling-1395-bundle:/bundle -e BUNDLE_PATH=/bundle throwtheswitch/madsciencelab-plugins:1.2.2-dev bash -c '
 W=/home/dev/w; for v in b a; do mkdir -p $W/$v; tar -C /$v --exclude=./tmp --exclude=./build --exclude=.git -cf - . | tar -C $W/$v -xf -; (cd $W/$v && bundle install --quiet >/dev/null); done; cd $W
 run() { bash a/trial/projects.sh $W/p-$1; PATHREF_KEY=$3 JOBS=3 bash a/trial/run.sh $W/$2 $W/p-$1 $W/o/$1; }
 run before b real & run real a real & run file a file & wait; cd o; ruby ../a/trial/summary.rb before real file' > "$3" 2>&1
