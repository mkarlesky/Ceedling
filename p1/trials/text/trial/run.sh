#!/bin/bash
# run.sh <ceedling tree> <projects dir> <out dir> [project...]   Runs each project twice, tests and release, JOBS at once.
export T=$1 P=$2 O=$3; shift 3; mkdir -p $O
export BUNDLE_GEMFILE=$T/Gemfile
one() {
 p=$1; [ -f $P/$p/project.yml ] || return 0
 cd $P/$p
 { echo "== files"; timeout 100 ruby -rbundler/setup $T/bin/ceedling files:test files:source files:header files:release 2>&1 | grep -vE "^$|NOTICE|Ceedling operations"
 for n in 1 2; do for k in test:all release; do echo "== $k, run $n"; timeout 300 ruby -rbundler/setup $T/bin/ceedling $k > $O/$p.$k.$n.log 2>&1; echo "exit $?"
  grep -E "ERROR|WARNING|PASSED:|FAILED:|TESTED:|Compiling|Linking|Mocking|multiple|undefined|No such" $O/$p.$k.$n.log | grep -vE "unity.c|runner.c"; done; done
 echo "== objects"; find -L build -name '*.o' | grep -vE 'vendor|unity.o|cmock.o|runner.o' | sort; } > $O/$p.txt 2>&1
}
export -f one
printf '%s\n' ${@:-$(cd $P; ls)} | xargs -P ${JOBS:-4} -I{} bash -c 'one {}'
