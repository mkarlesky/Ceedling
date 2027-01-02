. "$(dirname "$(realpath "$0")")/lib.sh"
T='void setUp(void){} void tearDown(void){}'
# The test mocks uart.h, and the source under test includes the file by its other name
for pp in none all; do
project mock_other_$pp; printf 'int hw_read(void);\n' > inc/hw_uart.h; ln -s hw_uart.h inc/uart.h
echo 'int app(void);' > inc/app.h; printf '#include "app.h"\n#include "hw_uart.h"\nint app(void){ return hw_read(); }\n' > src/app.c; printf '#include "hw_uart.h"\nint hw_read(void){ return 9; }\n' > src/hw_uart.c
printf '#include "unity.h"\n#include "app.h"\n#include "mock_uart.h"\n%s\nvoid test_m(void){ hw_read_ExpectAndReturn(3); TEST_ASSERT_EQUAL(3, app()); }\n' "$T" > test/test_app.c; sed -i "s/:none/:$pp/" project.yml
go "a source includes the mocked header by its other name, $pp" test:all &
done; wait
# One test links to a source that another test compiles by its header
project test_and_source; printf '#ifdef SELF\n#include "unity.h"\n%s\nvoid test_crc(void){ TEST_PASS(); }\n#endif\nint crc(void){ return 2; }\n' "$T" > src/crc.c; echo 'int crc(void);' > src/crc.h; ln -s ../src/crc.c test/test_crc.c
printf '#include "unity.h"\n#include "crc.h"\n%s\nvoid test_m(void){ TEST_ASSERT_EQUAL(2, crc()); }\n' "$T" > test/test_user.c; printf ':defines:\n  :test:\n    test_crc: [SELF]\n' >> project.yml
go "a test links to a source another test needs" test:all &
# The environment names the project file, or a mixin, by ~name
mkdir -p "$WORK/nothing"
( project tie_partial; mkdir -p src/a src/b common; printf '#include "cfg.h"\nint get(void){ return V; }\n' > common/uart.c; for d in a b; do ln -s ../../common/uart.c src/$d/uart.c; done; echo '#define V 1' > src/a/cfg.h; echo '#define V 2' > src/b/cfg.h; echo 'int get(void);' > inc/uart.h
printf '#include "unity.h"\n#include "uart.h"\n%s\nvoid test_g(void){ TEST_ASSERT_EQUAL(2, get()); }\n' "$T" > test/test_uart.c; sed -i "s#:include: .*#:include: ['inc']#" project.yml
go "uart.h alone, the wrong board taken" test:all ) &
wait
