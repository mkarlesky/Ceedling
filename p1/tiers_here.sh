#!/bin/bash
# The build tiers of one checkout, in the container, one after another. usage: tiers_here.sh <checkout> <out dir/prefix> <workers> <tier>...
A=$1 O=$2 N=$3; shift 3
docker run --rm -v "$A":/src:ro -v ceedling-1395-bundle:/bundle -e BUNDLE_PATH=/bundle -e CEEDLING_SPEC_PROCESSES="$N" throwtheswitch/madsciencelab-plugins:1.2.2-dev bash -c '
 mkdir -p /home/dev/c; tar -C /src --exclude=./tmp --exclude=.git -cf - . | tar -C /home/dev/c -xf -; cd /home/dev/c; bundle install --quiet >/dev/null
 for t in "$@"; do echo "== $t"; case $t in units|integration) bundle exec parallel_rspec -n '"$N"' spec/$t ;; *) bundle exec rake specs:$t:parallel ;; esac; done' _ "$@" > "$O.log" 2>&1
