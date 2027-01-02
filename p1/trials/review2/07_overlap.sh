. "$(dirname "$(realpath "$0")")/lib.sh"
T='void setUp(void){} void tearDown(void){}'
# Tests kept below the source directory, and a source linked beside two boards
project ov_boards; mkdir -p common src/board_a src/board_b src/tests; rmdir test
printf '#include "cfg.h"\nint get(void){ return V; }\n' > common/uart.c
for d in a b; do ln -s ../../common/uart.c src/board_$d/uart.c; done; echo '#define V 1' > src/board_a/cfg.h; echo '#define V 2' > src/board_b/cfg.h
for d in a b; do v=1; [ $d = b ] && v=2; printf '#include "unity.h"\nTEST_SOURCE_FILE("board_%s/uart.c")\nint get(void);\n%s\nvoid test_g(void){ TEST_ASSERT_EQUAL(%s, get()); }\n' $d "$T" $v > src/tests/test_$d.c; done
sed -i "s#:test: .*#:test: ['src/tests']#; s#:include: .*#:include: ['inc']#" project.yml
go "tests below :source, two boards" test:all
# An on-target self test: the release's own file, linked as a test that lies below :source and sorts first
project ov_self; mkdir -p src/a_tests; rmdir test
printf '#ifdef TEST\n#include "unity.h"\n%s\nvoid test_crc(void){ TEST_PASS(); }\n#endif\nint selftest_crc(void){ return 0; }\n' "$T" > src/selftest_crc.c
echo 'int selftest_crc(void); int main(void){ return selftest_crc(); }' > src/main.c
ln -s ../selftest_crc.c src/a_tests/test_crc.c
sed -i "s#:test: .*#:test: ['src/a_tests']#; s#:include: .*#:include: ['inc']#" project.yml
printf ':defines:\n  :test: [TEST]\n' >> project.yml
go "a test that links to a release source, both below :source" release
