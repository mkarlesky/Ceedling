. "$(dirname "$(realpath "$0")")/lib.sh"
T='void setUp(void){} void tearDown(void){}'
# As 07, where the directory of the test comes ahead of the source's
project ov_first; mkdir -p src/a_tests src/drv; rmdir test
printf '#ifdef TEST\n#include "unity.h"\n%s\nvoid test_crc(void){ TEST_PASS(); }\n#endif\nint selftest_crc(void){ return 0; }\n' "$T" > src/drv/selftest_crc.c
echo 'int selftest_crc(void); int main(void){ return selftest_crc(); }' > src/main.c
ln -s ../drv/selftest_crc.c src/a_tests/test_crc.c
sed -i "s#:test: .*#:test: ['src/a_tests']#; s#:include: .*#:include: ['inc']#" project.yml
printf ':defines:\n  :test: [TEST]\n' >> project.yml
go "release source that a test below :source links to" release
# The dropped-source warning, with and without a test below :source
project warn_plain; mkdir -p common src/a src/b src/tests; rmdir test
printf '#include "cfg.h"\nint INIT(void){ return 0; }\n' > common/uart.c
for d in a b; do ln -s ../../common/uart.c src/$d/uart.c; echo "#define INIT uart_${d}_init" > src/$d/cfg.h; done
echo 'int uart_a_init(void); int uart_b_init(void); int main(void){ return uart_a_init() + uart_b_init(); }' > src/main.c
sed -i "s#:test: .*#:test: ['src/tests']#; s#:include: .*#:include: ['inc']#" project.yml
go "no test file yet" release
project warn_overlap; cp -a "$WORK/warn_plain/." .; printf '#include "unity.h"\n%s\nvoid test_g(void){ TEST_PASS(); }\n' "$T" > src/tests/test_g.c
go "one test file below :source" release
