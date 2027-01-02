. "$(dirname "$(realpath "$0")")/lib.sh"
T='void setUp(void){} void tearDown(void){}'
# Two headers of two names for one file, both mocked in one test
project two_mocks
printf 'int impl_read(void);\n' > inc/impl_uart.h; ln -s impl_uart.h inc/uart.h
printf '#include "unity.h"\n#include "mock_uart.h"\n%s\nvoid test_m(void){ impl_read_ExpectAndReturn(3); TEST_ASSERT_EQUAL(3, impl_read()); }\n' "$T" > test/test_link.c
sed 's/mock_uart.h/mock_impl_uart.h/' test/test_link.c > test/test_impl.c
go "mock by either name" test:all
# Header guard variants: one header linked beside each of two boards' sources
project hdr_boards; mkdir -p src/a src/b common
echo 'int get(void);' > common/uart.h; for d in a b; do ln -s ../../common/uart.h src/$d/uart.h; echo "#define V ${d/a/1}" | sed 's/b/2/' > src/$d/cfg.h; printf '#include "uart.h"\n#include "cfg.h"\nint get(void){ return V; }\n' > common/uart.c; ln -sf ../../common/uart.c src/$d/uart.c; done
for d in a b; do v=1; [ $d = b ] && v=2; printf '#include "unity.h"\n#include "src/%s/uart.h"\nTEST_SOURCE_FILE("src/%s/uart.c")\n%s\nvoid test_g(void){ TEST_ASSERT_EQUAL(%s, get()); }\n' $d $d "$T" $v > test/test_board_$d.c; done
sed -i "s#:include: .*#:include: ['inc', '.']#" project.yml
go "header and source linked beside two boards" test:all
# The same with the header alone: Ceedling pairs src/b/uart.h with src/b/uart.c
project hdr_pair; cp -a "$WORK/hdr_boards/." .; sed -i '/TEST_SOURCE_FILE/d' test/*.c
go "the same, paired by the header's path" test:all
# Partials of a linked module
project partial_link
printf '#include "impl_uart.h"\nstatic int helper(int x){ return x + 1; }\nint impl_get(void){ return helper(1); }\n' > src/impl_uart.c; echo 'int impl_get(void);' > src/impl_uart.h
ln -s impl_uart.c src/uart.c; ln -s impl_uart.h src/uart.h
printf '#include "unity.h"\n#include "partials.h"\nTEST_PARTIAL_ALL_MODULE(uart)\n%s\nvoid test_g(void){ TEST_ASSERT_EQUAL(4, helper(3)); }\n' "$T" > test/test_uart.c
printf '#include "unity.h"\n#include "partials.h"\nTEST_PARTIAL_ALL_MODULE(impl_uart)\n%s\nvoid test_g(void){ TEST_ASSERT_EQUAL(4, helper(3)); }\n' "$T" > test/test_impl_uart.c
sed -i 's/:use_mocks: TRUE/:use_mocks: TRUE\n  :use_partials: TRUE/; s/:none/:all/' project.yml
go "Partials by either name" test:all
# A support file that links to another, and a support file that links to a source
project support_link; mkdir -p test/support
sed -i "s#:test: .*#:test: ['test/**', '-:test/support']\n  :support: ['test/support']#" project.yml
echo 'int shared_help(void){ return 5; }' > src/shared_help.c; ln -s ../../src/shared_help.c test/support/help.c
printf '#include "unity.h"\nint shared_help(void);\n%s\nvoid test_g(void){ TEST_ASSERT_EQUAL(5, shared_help()); }\n' "$T" > test/test_s.c
go "support file links to a source" test:all
project support_two; mkdir -p test/support/x test/support/y
sed -i "s#:test: .*#:test: ['test/**', '-:test/support/**']\n  :support: ['test/support/**']#" project.yml
printf '#include "nm.h"\nint NM(void){ return 5; }\n' > inc/help.inc; for d in x y; do ln -s ../../../inc/help.inc test/support/$d/help_$d.c; echo "#define NM help_$d" > test/support/$d/nm.h; done
printf '#include "unity.h"\nint help_x(void); int help_y(void);\n%s\nvoid test_g(void){ TEST_ASSERT_EQUAL(10, help_x()+help_y()); }\n' "$T" > test/test_s.c
go "two support links with a header each" test:all
# A link that leads nowhere, in each list
project dangling; ln -s nowhere.c src/gone.c; ln -s nowhere.c test/test_gone.c; ln -s nowhere.h inc/gone.h
printf '#include "unity.h"\n%s\nvoid test_g(void){ TEST_PASS(); }\n' "$T" > test/test_s.c
go "links that lead nowhere" test:test_s
