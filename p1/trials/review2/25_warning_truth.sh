. "$(dirname "$(realpath "$0")")/lib.sh"
T='void setUp(void){} void tearDown(void){}'
project other; mkdir -p common test/spi test/uart; printf '#include "unity.h"\n%s\nvoid test_c(void){ TEST_PASS(); }\n' "$T" > common/port.c
cp common/port.c test/test_other.c; ln -s ../../common/port.c test/spi/test_spi_port.c; ln -s ../../common/port.c test/uart/test_uart_port.c
go "one other test asked for" test:test_other
# A directory of links to every test, as some projects keep for an IDE or a runner
project many; mkdir -p test/mod test/all; for i in $(seq 25); do sed "s/test_c/test_c$i/" "$WORK/other/common/port.c" > test/mod/test_m$i.c; ln -s ../mod/test_m$i.c test/all/test_all_m$i.c; done
( cp -a . "$WORK/many_new"; cd "$WORK/many_new"; bundle exec ruby "$NEW/bin/ceedling" test:test_m1 > out 2>&1; echo "== 25 links, one test asked for: $(grep -c 'leaves out a test' out) warnings, $(wc -l < out) lines of output" )
# A release source reached by a directory and a file that is a link, with a fix followed to the letter
project fix; mkdir -p common src/a src/b; printf '#include "cfg.h"\nint INIT(void){ return 0; }\n' > common/uart.c; for d in a b; do ln -s ../../common/uart.c src/$d/uart.c; echo "#define INIT uart_${d}_init" > src/$d/cfg.h; done
echo 'int uart_a_init(void); int uart_b_init(void); int main(void){ return uart_a_init() + uart_b_init(); }' > src/main.c; sed -i "s/:include: .*/:include: ['inc']/" project.yml
rm src/b/uart.c; cp common/uart.c src/b/uart.c
go "the fix: one link replaced by a copy" release
