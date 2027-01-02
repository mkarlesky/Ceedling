# q17.sh <dir> <ceedling>: how a Partial's directory reads with each way of writing it
export LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8; D=$1; C=$2
t() { rm -rf $D; mkdir -p $D/src/hal $D/test; cd $D; echo 'int u(void);' > src/hal/uart.h; printf '#include "uart.h"\nstatic int p(void){return 1;}\nint u(void){return p();}\n' > src/hal/uart.c
printf '#include "unity.h"\n#include "ceedling.h"\n#include TEST_PARTIAL_PRIVATE_MODULE_AT(%s, uart)\nvoid setUp(void){}\nvoid tearDown(void){}\nvoid test_a(void){TEST_ASSERT_EQUAL_INT(1,p());}\n' "$1" > test/test_a.c
printf ':project:\n  :build_root: build\n  :use_partials: TRUE\n  :use_test_preprocessor: :all\n  :use_mocks: TRUE\n:paths:\n  :test: [test]\n  :source: ["src/**"]\n  :include: ["src/**"]\n' > project.yml
ruby $C/bin/ceedling test:all > log 2>&1; echo "== $1 | exit $?"; grep -E ':PASS|EXCEPTION|ERROR|error:|backslash' log | head -4 | cut -c1-300; }
t 'src/hal'; t 'src\hal'; t '"src/hal"'; t '"src\hal"'; t '"src\\hal"'
