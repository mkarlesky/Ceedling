# variants_src.sh <dir> name=<tree>...: one shared source linked into two boards, each with its own cfg.h beside the link
export LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8; D=$1; shift
for v in "$@"; do n=${v%%=*}; C=${v#*=}; for want in 2 1; do rm -rf $D; mkdir -p $D/{test,common,src/board_a,src/board_b}; cd $D
printf '#include "cfg.h"\nint uart_rate(void){return RATE;}\n' > common/uart.c; echo 'int uart_rate(void);' > src/uart.h
for b in a b; do ln -s ../../common/uart.c src/board_$b/uart.c; done; echo '#define RATE 1' > src/board_a/cfg.h; echo '#define RATE 2' > src/board_b/cfg.h
printf '#include "unity.h"\n#include "uart.h"\nTEST_SOURCE_FILE("src/board_b/uart.c")\nvoid setUp(void){}\nvoid tearDown(void){}\nvoid test_rate_of_board_b(void){TEST_ASSERT_EQUAL_INT(%s,uart_rate());}\n' $want > test/test_b.c
printf ':project:\n  :build_root: build\n:paths:\n  :test: [test]\n  :source: ["src/**"]\n  :include: [src]\n' > project.yml
ruby $C/bin/ceedling test:all > log 2>&1; x=$?; echo "$n | board_b's rate is 2, the test expects $want | exit $x | $(grep -E ':PASS|:FAIL|WARN|EXCEPTION' log | cut -c1-220 | tr '\n' '~')"; done; done
