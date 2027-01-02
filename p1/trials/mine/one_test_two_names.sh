W=$1; cd $2
for v in p1-plan p1-both; do rm -rf $v; cp -R p $v; ( cd $v; echo "== $v"
run() { bash $W/worktrees/$v/../../x 2>/dev/null; ruby $W/worktrees/$v/bin/ceedling test:all > log 2>&1; x=$?; echo "$1: exit $x | $(grep -E 'TESTED|PASSED|FAILED|Compiling uart|rror:|Undefined|EXCEPTION' log | tr -s ' ' | cut -c1-150 | tr '\n' '~')"; }
run first; run again; printf '#define UART_INIT uart_b_init\n#define UART_ID 5\n' > src/b/uart_cfg.h; run "board b's cfg.h edited"
printf 'int plain(void){return 1;}\n' > shared/plain.c; for d in a b; do ln -s ../../shared/plain.c src/$d/plain_$d.c; printf 'int plain(void);\n' > src/$d/plain_$d.h; done
printf '#include "unity.h"\n#include "plain_a.h"\n#include "plain_b.h"\nvoid setUp(void){} void tearDown(void){}\nvoid test_p(void){ TEST_ASSERT_EQUAL(1, plain()); }\n' > test/test_p.c; run "one plain source asked for by two names" ); done
