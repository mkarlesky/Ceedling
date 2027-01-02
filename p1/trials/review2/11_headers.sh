. "$(dirname "$(realpath "$0")")/lib.sh"
T='void setUp(void){} void tearDown(void){}'
# Two boards link to one header, which reads the cfg.h beside it. The mock's functions come from the board on the search path
project mock_boards; mkdir -p src/a src/b common
printf '#include "cfg.h"\n#if HAS_TX\nint tx(void);\n#else\nint rx(void);\n#endif\n' > common/uart.h
for d in a b; do ln -s ../../common/uart.h src/$d/uart.h; done; echo '#define HAS_TX 0' > src/a/cfg.h; echo '#define HAS_TX 1' > src/b/cfg.h
for p in '"src/b"'; do printf '#include "unity.h"\n#include "mock_uart.h"\nTEST_INCLUDE_PATH(%s)\n%s\nvoid test_m(void){ tx_ExpectAndReturn(3); TEST_ASSERT_EQUAL(3, tx()); }\n' "$p" "$T" > test/test_b.c; done
sed -i "s/:none/:mocks/; s#:include: .*#:include: ['inc', 'src/a', 'src/b']#" project.yml
go "mock of the board on the search path" test:all
project mock_boards_all; cp -a "$WORK/mock_boards/." .; sed -i "s/:mocks/:all/" project.yml
go "the same, :all" test:all
project mock_boards_path; cp -a "$WORK/mock_boards/." .; sed -i 's#"mock_uart.h"#"b/mock_uart.h"#; /TEST_INCLUDE_PATH/d' test/test_b.c; sed -i "s#:include: .*#:include: ['inc', 'src', 'src/a', 'src/b']#" project.yml
go "mock named by its board's path" test:all
project mock_order; cp -a "$WORK/mock_boards/." .; sed -i '/TEST_INCLUDE_PATH/d' test/test_b.c; sed -i "s#:include: .*#:include: ['inc', 'src/b', 'src/a']#" project.yml
go "search path order alone" test:all
# Mocks of two headers that are one file, by two names, in two tests
project two_mocks
printf 'int hw_read(void);\n' > inc/hw_uart.h; ln -s hw_uart.h inc/uart.h
printf '#include "unity.h"\n#include "mock_uart.h"\n%s\nvoid test_m(void){ hw_read_ExpectAndReturn(3); TEST_ASSERT_EQUAL(3, hw_read()); }\n' "$T" > test/test_link.c
sed 's/mock_uart.h/mock_hw_uart.h/' test/test_link.c > test/test_hw.c
go "mock by either name" test:all
# Partials of a module by either of its names
project partial_link
printf '#include "impl_uart.h"\nstatic int helper(int x){ return x + 1; }\nint impl_get(void){ return helper(1); }\n' > src/impl_uart.c; echo 'int impl_get(void);' > src/impl_uart.h
ln -s impl_uart.c src/uart.c; ln -s impl_uart.h src/uart.h
for m in uart impl_uart; do printf '#include "unity.h"\n#include "ceedling.h"\nTEST_PARTIAL_ALL_MODULE(%s)\n%s\nvoid test_g(void){ TEST_ASSERT_EQUAL(4, helper(3)); }\n' $m "$T" > test/test_$m.c; done
sed -i 's/:use_mocks: TRUE/:use_mocks: TRUE\n  :use_partials: TRUE/; s/:none/:all/' project.yml
go "Partials by either name" test:all
