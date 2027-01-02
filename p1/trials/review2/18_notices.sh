. "$(dirname "$(realpath "$0")")/lib.sh"
T='void setUp(void){} void tearDown(void){}'
SHOW="$show|lines"
boards() { mkdir -p src/a src/b common; printf '#include "cfg.h"\nint get(void){ return V; }\n' > common/uart.c; for d in a b; do ln -s ../../common/uart.c src/$d/uart.c; done; echo '#define V 1' > src/a/cfg.h; echo '#define V 2' > src/b/cfg.h; sed -i "s#:include: .*#:include: ['inc']#" project.yml; }
project tie_source; boards; echo 'int get(void);' > inc/uart.h
printf '#include "unity.h"\n#include "uart.h"\n%s\nvoid test_g(void){ TEST_ASSERT_EQUAL(1, get()); }\n' "$T" > test/test_uart.c
go "uart.h names two linked sources" test:all &
project both_links; boards; sed -i 's/get(void)/GET(void)/' common/uart.c; echo '#define GET get_a' >> src/a/cfg.h; echo '#define GET get_b' >> src/b/cfg.h
printf '#include "unity.h"\nTEST_SOURCE_FILE("a/uart.c")\nTEST_SOURCE_FILE("b/uart.c")\nint get_a(void); int get_b(void);\n%s\nvoid test_g(void){ TEST_ASSERT_EQUAL(3, get_a()+get_b()); }\n' "$T" > test/test_uart.c
go "one test, both links" test:all gcov:all &
project rel_one; boards; echo 'int main(void){return 0;}' > src/main.c; rmdir test; mkdir test
go "release:compile of a second name" release:compile:b/uart.c &
wait
