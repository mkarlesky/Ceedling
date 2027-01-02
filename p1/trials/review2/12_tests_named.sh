. "$(dirname "$(realpath "$0")")/lib.sh"
T='void setUp(void){} void tearDown(void){}'
t2() { mkdir -p common test/spi test/uart; printf '#include "unity.h"\n#include "cfg.h"\n%s\nvoid test_c(void){ TEST_ASSERT_EQUAL(1, CFG); }\n' "$T" > common/port.c
ln -s ../../common/port.c test/spi/test_spi_port.c; ln -s ../../common/port.c test/uart/test_uart_port.c; echo '#define CFG 1' > test/spi/cfg.h; echo '#define CFG 2' > test/uart/cfg.h; }
project named; t2
go "test:<name> of the second name" test:test_uart_port
go "test:path of the second name" 'test:path[uart]'
go "test:pattern of both" 'test:pattern[port]'
go "test:<path>" test:test/uart/test_uart_port.c
go "both by name in one command" test:test_spi_port test:test_uart_port
go "gcov by name" gcov:test_uart_port
# A support file is asked for, two same-name links whose objects differ, by test:path with a source-dir
project edit; t2; echo '#define CFG 1' > test/uart/cfg.h
go "first" test:all
for t in OLD NEW; do cd "$WORK/run-edit-$t"; sed -i 's/EQUAL(1/EQUAL(5/' common/port.c; bundle exec ruby "${!t}/bin/ceedling" test:all > out.3 2>&1; echo "== after an edit to the target | $t | exit $?"; grep -E 'TESTED|PASSED|FAILED|Compiling test_' out.3; done
