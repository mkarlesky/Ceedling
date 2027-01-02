require_relative 'common'
# Letter case, links and hard links. File.identical? follows a link, so a link left out stands for its target
FOO = { 'src/foo.c' => "int foo(void){return 1;}\n", 'src/foo.h' => "int foo(void);\n" }
T   = "#include \"unity.h\"\nvoid setUp(void){}\nvoid tearDown(void){}\nvoid test_it(void){TEST_ASSERT_EQUAL_INT(1,1);}\n"
SLIP = { files: { test: ['-:test/test_foo.c'] } }
H.add 'test:foo, test_foo.c left out is a link to test_Foo.c', files: FOO.merge( 'test/test_Foo.c' => T, 'test/test_foo.c' => [:link, 'test_Foo.c'] ), config: SLIP, tasks: [%w[test:foo]], keep: SHOW
H.add 'test:foo, test_foo.c left out is a hard link to test_Foo.c', files: FOO.merge( 'test/test_Foo.c' => T ), setup: 'ln test/test_Foo.c test/test_foo.c', config: SLIP, tasks: [%w[test:foo]], keep: SHOW
H.add 'header in another case by a link that is left out', files: { 'src/Uart.h' => "#define U 1\nint a(void);\n", 'src/uart.h' => [:link, 'Uart.h'], 'src/a.c' => "#include \"uart.h\"\nint a(void){return U;}\n", 'test/test_a.c' => H.test( 'uart', 'a()' ).sub( 'test_uart', 'test_a' ) }, config: { files: { include: ['-:src/uart.h'] }, project: { use_test_preprocessor: :all } }, tasks: [%w[test:a]], runs: 2, keep: SHOW
# A name typed with a path that is longer than the listed one
H.add 'an include of ./Uart.h for uart.h in the root', files: { 'uart.h' => "#define U 1\nint a(void);\n", 'src/a.c' => "#include \"uart.h\"\nint a(void){return U;}\n", 'test/test_a.c' => H.test( 'a', 'a()' ).sub( '"a.h"', '"./Uart.h"' ) }, config: { paths: { include: ['.'] } }, tasks: [%w[test:a]], keep: SHOW
H.add 'TEST_SOURCE_FILE of ./UART.c for uart.c in the root', files: { 'uart.c' => "int a(void){return 1;}\n", 'src/a.h' => "int a(void);\n", 'test/test_a.c' => H.test( 'a', 'a()' ) + "TEST_SOURCE_FILE(\"./UART.c\")\n" }, config: { paths: { source: ['.'] } }, tasks: [%w[test:a]], keep: SHOW
H.add 'test:./FOO for a test in the root', files: FOO.merge( 'test_foo.c' => T ), config: { paths: { test: ['.'] } }, tasks: [%w[test:./FOO], %w[test:./test_FOO.c], %w[test:x/../FOO]], keep: SHOW
H.add 'mock of ./Uart.h for uart.h in the root', files: { 'uart.h' => "int a(void);\n", 'test/test_a.c' => H.test( 'a', '1' ).sub( '"a.h"', '"mock_Uart.h"' ) }, config: { paths: { include: ['.'], source: [] } }, tasks: [%w[test:a]], keep: SHOW

# Launcher: ~name
PRJ = H::CONFIG.merge( project: H::CONFIG[:project].merge( build_root: 'b2' ) ).to_yaml
H.add 'a file, not a directory, named ~mine.yml', files: AB.merge( '~mine.yml' => PRJ ), tasks: [%w[test:a --project=~mine.yml], %w[test:a --project=./~mine.yml], %w[test:a --mixin=~mine.yml]], keep: SHOW
H.add 'a directory ~cfg', files: AB.merge( '~cfg/p.yml' => PRJ, '~cfg/m.yml' => "---\n:project:\n  :build_root: b3\n" ), tasks: [%w[test:a --project=~cfg/p.yml], %w[test:a --mixin=~cfg/m.yml], ['sh', 'ls -d b*'], %w[test:a --logfile=~cfg/x.log], ['sh', 'find . -name "x.log"'], %w[new ~cfg/n], ['sh', 'ls "~cfg"']], keep: SHOW
H.add 'an account root, and no directory', files: AB, tasks: [%w[new ~root/p1verify], ['sh', 'ls -d ~root/p1verify "~root"; rm -rf ~root/p1verify'], %w[test:a --logfile=~root/p1x.log], ['sh', 'ls ~root/p1x.log; find . -name p1x.log; rm -f ~root/p1x.log']], keep: /SEEN|EXCEPTION|ERROR|created|Running/
H.add 'the environment: CEEDLING_MAIN_PROJECT_FILE=~cfg/p.yml', files: AB.merge( '~cfg/p.yml' => PRJ ), env: { 'CEEDLING_MAIN_PROJECT_FILE' => '~cfg/p.yml', 'CEEDLING_PROJECT_FILE' => '~cfg/p.yml' }, tasks: [%w[test:a], ['sh', 'ls -d b*']], keep: SHOW
H.add 'mixin names and load paths with ~', files: AB.merge( '~mix/m.yml' => "---\n:project:\n  :build_root: b4\n", 'mix/~odd.yml' => "---\n:project:\n  :build_root: b5\n" ), config: { mixins: { enabled: ['m'], load_paths: ['~mix'] } }, tasks: [%w[test:a], %w[test:a --mixin=~odd], ['sh', 'ls -d b*']], keep: SHOW
H.add 'a mixin ~odd named on the command line, found in a load path', files: AB.merge( 'mix/~odd.yml' => "---\n:project:\n  :build_root: b5\n" ), config: { mixins: { enabled: [], load_paths: ['mix'] } }, tasks: [%w[test:a --mixin=~odd], ['sh', 'ls -d b*']], keep: SHOW
H.add 'two spellings of one --mixin, another between', files: AB.merge( 'mix/dev.yml' => "---\n:project:\n  :build_root: bdev\n", 'mix/strict.yml' => "---\n:project:\n  :build_root: bstrict\n" ), tasks: [%w[test:a --mixin=mix/dev.yml --mixin=mix/strict.yml --mixin=./mix/dev.yml], ['sh', 'ls -d b*'], %w[test:a --mixin=mix/dev.yml --mixin=mix/strict.yml --mixin=mix/dev.yml], ['sh', 'ls -d b*']], keep: SHOW

# One search path for one directory: the order of -I
H.add 'a link and its target, an override between them', files: { 'real/p.h' => "#define P 1\n", 'mid/p.h' => "#define P 2\n", 'lnk' => [:link, 'real'], 'src/a.h' => "int a(void);\n", 'src/a.c' => "#include \"a.h\"\n#include \"p.h\"\nint a(void){return P;}\n", 'test/test_a.c' => H.test( 'a' ) }, config: { paths: { include: ['src', 'lnk', 'mid', 'real'] } }, tasks: [%w[test:a]], keep: SHOW
