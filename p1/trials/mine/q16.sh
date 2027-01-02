# q16.sh <base dir> name=<ceedling>...: one passing project, in a plain root and in a root named a\b
export LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8
B=$1; shift
mk() { rm -rf "$1"; mkdir -p "$1/src" "$1/test"; cd "$1"; echo 'int a(void);' > src/a.h; echo 'int a(void){return 1;}' > src/a.c
printf '#include "unity.h"\n#include "a.h"\nvoid setUp(void){}\nvoid tearDown(void){}\nvoid test_a(void){TEST_ASSERT_EQUAL_INT(1,a());}\n' > test/test_a.c
printf ':project:\n  :build_root: build\n:paths:\n  :test: [test]\n  :source: [src]\n  :include: [src]\n:release_build:\n  :output: app\n' > project.yml; }
for v in "$@"; do n=${v%%=*}; C=${v#*=}
 for d in "$B/plain" "$B/a\\b"; do for t in test:all test:a files:source; do mk "$d"
  ruby "$C/bin/ceedling" $t > log 2>&1; printf '%s\n' "== $n | ${d##*/} | $t | exit $?"; grep -v '^$' log | tail -12 | cut -c1-200; done; done; done
