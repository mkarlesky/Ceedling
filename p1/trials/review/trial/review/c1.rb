require_relative 'harness'
require_relative 'common'
AB = H.mod( 'a' ).merge( MAIN )
head = "#include \"unity.h\"\nvoid setUp(void) {}\nvoid tearDown(void) {}\n"
# Letter case: the file the user wrote is on the disk, and the project leaves it out
H.add 'test:foo, where test_foo.c is left out and test_Foo.c is not', files: AB.merge( 'test/test_foo.c' => head + "void test_old(void) { TEST_FAIL_MESSAGE(\"old\"); }\n", 'test/test_Foo.c' => head + "void test_new(void) { TEST_PASS(); }\n" ),
  config: { files: { test: ['-:test/test_foo.c'] } }, tasks: [%w[test:foo], %w[test:Foo]]
H.add 'source of another letter case left out', files: MAIN.merge( 'src/uart.h' => "int uart(void);\n", 'src/uart.c' => "int uart(void){return 1;}\n", 'src/Uart.c' => "int uart(void){return 2;}\n", 'test/test_u.c' => "#include \"unity.h\"\n#include \"uart.h\"\nTEST_SOURCE_FILE(\"uart.c\")\nvoid setUp(void) {}\nvoid tearDown(void) {}\nvoid test_u(void) { TEST_ASSERT_EQUAL_INT(1, uart()); }\n" ),
  config: { files: { source: ['-:src/uart.c'] } }, tasks: [%w[test:all]]
H.add 'source of another letter case left out, by convention', files: MAIN.merge( 'src/uart.h' => "int uart(void);\n", 'src/uart.c' => "int uart(void){return 1;}\n", 'src/Uart.c' => "int uart(void){return 2;}\n", 'test/test_u.c' => H.test( 'uart' ) ),
  config: { files: { source: ['-:src/uart.c'] } }, tasks: [%w[test:all]]
H.add 'mock header of another letter case', files: MAIN.merge( 'src/uart.h' => "int uart(void);\n", 'src/Uart.h' => "int uart2(void);\n", 'test/test_u.c' => "#include \"unity.h\"\n#include \"mock_uart.h\"\nvoid setUp(void) {}\nvoid tearDown(void) {}\nvoid test_u(void) { uart_ExpectAndReturn(1); TEST_ASSERT_EQUAL_INT(1, uart()); }\n" ),
  config: { files: { include: ['-:src/uart.h'] } }, tasks: [%w[test:all]]
# `..` after a link, in :paths
LNK = { 'shared/sdk/x.h' => "\n", 'vendor/sdk' => [:link, '../shared/sdk'], 'vendor/port/inc/port.h' => "#define PORT 1\n", 'shared/port/inc/port.h' => "#define PORT 2\n",
  'test/test_p.c' => "#include \"unity.h\"\n#include \"port.h\"\nvoid setUp(void) {}\nvoid tearDown(void) {}\nvoid test_p(void) { TEST_ASSERT_EQUAL_INT(1, PORT); }\n" }.merge( MAIN )
H.add 'climb after a link in :paths include', files: LNK, config: { paths: { include: ['src/**', 'vendor/sdk/../port/inc'] } }, tasks: [%w[test:all], %w[paths:include]], keep: /./
H.add 'climb after a link in :paths source', files: LNK.merge( 'vendor/port/inc/port.c' => "int port(void){return 1;}\n", 'shared/port/inc/port.c' => "int port(void){return 2;}\n" ), config: { paths: { source: ['src/**', 'vendor/sdk/../port/inc'] } }, tasks: [%w[files:source]], keep: /•|ERR|EXC/
H.add 'climb after a link in :files', files: LNK.merge( 'vendor/port/p.c' => "\n", 'shared/port/p.c' => "\n" ), config: { files: { source: ['vendor/sdk/../port/p.c'] } }, tasks: [%w[files:source]], keep: /•|ERR|EXC/
H.add 'climb after a link in the build root', files: AB.merge( 'shared/sdk/x.h' => "\n", 'vendor/sdk' => [:link, '../shared/sdk'] ), config: { project: { build_root: 'vendor/sdk/../build' } }, tasks: [%w[test:all], %w[test:all]], keep: /Running|ERR|EXC/
# One shared test directory reached by two links, each with defines of its own
H.add 'shared test directory by two links, defines by path', files: MAIN.merge( 'shared/test_c.c' => head + "void test_c(void) { TEST_ASSERT_EQUAL_INT(1, WHICH); }\n", 'test/uart/common' => [:link, '../../shared'], 'test/spi/common' => [:link, '../../shared'] ),
  config: { paths: { test: ['test/uart/common', 'test/spi/common'] }, defines: { test: { 'test/uart/*' => ['WHICH=1'], 'test/spi/*' => ['WHICH=2'], '*' => ['WHICH=1'] } } }
# A hook that moves a link
hal = { 'hal_a/hal.h' => "int hal(void);\n", 'hal_b/hal.h' => "int hal(void);\n", 'hal_a/hal.c' => "#include \"hal.h\"\nint hal(void){return 1;}\n", 'hal_b/hal.c' => "#include \"hal.h\"\nint hal(void){return 1;}\n", 'src/hal' => [:link, '../hal_a'], 'test/test_hal.c' => H.test( 'hal' ),
  'test/test_h2.c' => "#include \"unity.h\"\n#include \"hal/hal.h\"\n#include \"mock_hal.h\"\nvoid setUp(void) {}\nvoid tearDown(void) {}\nvoid test_h2(void) { hal_ExpectAndReturn(4); TEST_ASSERT_EQUAL_INT(4, hal()); }\n" }
H.add 'a hook moves a link', files: MAIN.merge( hal ).merge( H.plugin( "def pre_test_build(_c, _t) = system( 'ln -sfn ../hal_b src/hal' )\ndef pre_release_build(_t) = system( 'ln -sfn ../hal_a src/hal' )" ) ), config: H.merge( H::MINE, project: { release_build: true }, files: { source: ['+:src/hal/hal.c'] } ), runs: 2, tasks: [%w[test:all release]]
