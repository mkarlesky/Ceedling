. "$(dirname "$(realpath "$0")")/lib.sh"
T='void setUp(void){} void tearDown(void){}'
project partial_link
printf '#include "impl_uart.h"\nstatic int helper(int x){ return x + 1; }\nint impl_get(void){ return helper(1); }\n' > src/impl_uart.c; echo 'int impl_get(void);' > src/impl_uart.h
ln -s impl_uart.c src/uart.c; ln -s impl_uart.h src/uart.h
for m in uart impl_uart; do printf '#include "unity.h"\n#include "ceedling.h"\n#include TEST_PARTIAL_ALL_MODULE(%s)\n%s\nvoid test_g(void){ TEST_ASSERT_EQUAL(4, helper(3)); }\n' $m "$T" > test/test_$m.c; done
sed -i 's/:use_mocks: TRUE/:use_mocks: TRUE\n  :use_partials: TRUE/' project.yml
go "Partials by either name" test:all &
# Two boards link to one module, each with its own cfg.h. The Partial takes the board on the search path
project partial_boards; mkdir -p src/a src/b common
printf '#include "uart.h"\n#include "cfg.h"\nstatic int helper(void){ return V; }\nint get(void){ return helper(); }\n' > common/uart.c; echo 'int get(void);' > common/uart.h
for d in a b; do ln -s ../../common/uart.c src/$d/uart.c; ln -s ../../common/uart.h src/$d/uart.h; done; echo '#define V 1' > src/a/cfg.h; echo '#define V 2' > src/b/cfg.h
printf '#include "unity.h"\n#include "ceedling.h"\nTEST_INCLUDE_PATH("src/b")\n#include TEST_PARTIAL_ALL_MODULE(uart)\n%s\nvoid test_g(void){ TEST_ASSERT_EQUAL(2, helper()); }\n' "$T" > test/test_uart.c
sed -i "s/:use_mocks: TRUE/:use_mocks: TRUE\n  :use_partials: TRUE/; s#:include: .*#:include: ['inc']#" project.yml
go "Partial of a module two boards link to" test:all &
wait
