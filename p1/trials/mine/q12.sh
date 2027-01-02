C=$1 D=$2; export LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8 BUNDLE_GEMFILE=$3
t() { rm -rf $D; mkdir -p $D/src $D/test; cd $D; echo 'int a(void);' > src/a.h; echo 'int a(void){return 1;}' > src/a.c; printf '#include "unity.h"\n#include "a.h"\nvoid setUp(void){}\nvoid tearDown(void){}\nvoid test_a(void){TEST_ASSERT_EQUAL_INT(1,a());}\n' > test/test_a.c; printf ":project:\n  :build_root: build\n:paths:\n  :test: [$2]\n  :source: [$3]\n  :include: [$4]\n$5" > project.yml; shift 0; ruby $C/bin/ceedling $6 > log 2>&1; echo "$1 | $6 | exit $? | $(grep -E ':PASS|ERROR|WARN|EXC' log | cut -c1-190 | head -4 | tr '\n' '~')"; }
t 'plain missing :include' test src "src, 'vendor/none'" '' test:all
t 'glob whose base is missing' "'tset/**'" src src '' test:all
t 'glob whose base is there, no match' test src "src, 'src/gen*/'" '' test:all
t 'mixed good and missing glob' "test, 'tset/**'" src src '' test:all
t ':files plain missing' test src src ":files:\n  :source: ['src/none.c']\n" test:all
t ':files glob matches none' test src src ":files:\n  :source: ['src/none*.c']\n" test:all
t ':test dir there, empty of tests' src src src '' test:all
t 'missing :libraries' test src src "  :libraries: ['lib/none']\n" test:all
t 'missing, help' test src "src, 'vendor/none'" '' help
t 'missing, clean' test src "src, 'vendor/none'" '' clean
