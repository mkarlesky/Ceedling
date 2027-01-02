. "$(dirname "$(realpath "$0")")/lib.sh"
T='void setUp(void){} void tearDown(void){}'
plug() { mkdir -p plugins/mine/lib; { printf "require 'ceedling/plugins/plugin'\nclass Mine < Plugin\n"; cat; echo end; } > plugins/mine/lib/mine.rb; sed -i 's#stdout\]#stdout, mine]\n  :load_paths: [plugins]#' project.yml; }
# A plugin adds a linked source, in a directory with a header of its own, and a test names it
project add_link; mkdir extra; printf '#include "cfg.h"\nint get(void){ return V; }\n' > src/uart.c; echo '#define V 1' > src/cfg.h; ln -s ../src/uart.c extra/uart_x.c; echo '#define V 2' > extra/cfg.h
printf '#include "unity.h"\nTEST_SOURCE_FILE("extra/uart_x.c")\nint get(void);\n%s\nvoid test_g(void){ TEST_ASSERT_EQUAL(2, get()); }\n' "$T" > test/test_x.c
plug <<'R'
  def setup; [COLLECTION_ALL_SOURCE, COLLECTION_EXISTING_TEST_BUILD_INPUT].each { |list| list << 'extra/uart_x.c' }; end
R
go "a plugin adds a link with <<" test:all &
sleep 0.5
project add_test; mkdir -p more; printf '#include "unity.h"\n%s\nvoid test_g(void){ TEST_PASS(); }\n' "$T" > test/test_x.c; ln -s ../test/test_x.c more/test_y.c
plug <<'R'
  def setup; COLLECTION_ALL_TESTS << 'more/test_y.c'; end
R
go "a plugin adds a linked test with <<" test:all test:test_y &
sleep 0.5; 
# A plugin takes a test out, and the hook then makes a link to it that sorts first
project back; printf '#include "unity.h"\n%s\nvoid test_g(void){ TEST_PASS(); }\n' "$T" > test/test_fast.c; cp test/test_fast.c test/test_slow.c
plug <<'R'
  def setup; @ceedling[:configurator].redefine_element( :collection_all_tests, COLLECTION_ALL_TESTS.reject { |t| t.include?( 'test/test_slow' ) } ); end
  def pre_test_build(*); File.symlink( 'test_slow.c', 'test/test_a_link.c' ) unless File.symlink?( 'test/test_a_link.c' ); end
R
go "a test taken out, and a link the hook makes" test:all &
wait
project fix_minus; mkdir -p common test/spi test/uart; printf '#include "unity.h"\n%s\nvoid test_c(void){ TEST_PASS(); }\n' "$T" > common/port.c
ln -s ../../common/port.c test/spi/test_spi_port.c; ln -s ../../common/port.c test/uart/test_uart_port.c; printf ":files:\n  :test: ['-:test/uart/test_uart_port.c']\n" >> project.yml
go "the warning's second fix" test:all &
sleep 0.5
# The names of both tests, filtered by :test_file_prefix and a block
project block; cp -a "$WORK/fix_minus/." .; sed -i '/:files:/,$d' project.yml
plug <<'R'
  def setup; @ceedling[:configurator].redefine_element( :collection_all_tests, COLLECTION_ALL_TESTS.to_a.grep( /uart/ ) ); end
R
go "a plugin keeps uart by to_a.grep" test:all &
wait
