. "$(dirname "$(realpath "$0")")/lib.sh"
T='void setUp(void){} void tearDown(void){}'
t2() { mkdir -p common test/spi test/uart; printf '#include "unity.h"\n%s\nvoid test_c(void){ TEST_PASS(); }\n' "$T" > common/port.c
ln -s ../../common/port.c test/spi/test_spi_port.c; ln -s ../../common/port.c test/uart/test_uart_port.c; }
plug() { mkdir -p plugins/mine/lib; printf "require 'ceedling/plugins/plugin'\nclass Mine < Plugin; end\n" > plugins/mine/lib/mine.rb; sed -i 's#stdout\]#stdout, mine]\n  :load_paths: [plugins]#' project.yml; }
# A plugin's own task that hands the invoker the tests of one directory
project own_task; t2; plug
cat > plugins/mine/mine.rake <<'R'
namespace :mine do
  task( uart: [:prepare] ) { @ceedling[:test_invoker].setup_and_invoke( tests: Dir['test/uart/test_*.c'] ) }
  task( one_by_one: [:prepare] ) { Dir['test/**/test_*.c'].sort.each { |t| @ceedling[:test_invoker].setup_and_invoke( tests: [t] ) } }
end
R
go "a plugin's task over one directory" mine:uart
go "a plugin's task, test by test" mine:one_by_one
project gcov_named; t2; echo 'int f(void){return 1;}' > src/f.c; echo 'int f(void);' > src/f.h; sed -i 's/#include "unity.h"/#include "unity.h"\n#include "f.h"/; s/TEST_PASS()/TEST_ASSERT_EQUAL(1,f())/' common/port.c
sed -i "s#stdout\]#stdout, gcov, report_tests_log_factory]#" project.yml; printf ':gcov:\n  :utilities: [gcovr]\n  :reports: [HtmlBasic]\n:report_tests_log_factory:\n  :reports: [junit]\n' >> project.yml
go "gcov and JUnit by the second name" gcov:test_uart_port test:test_uart_port
for t in OLD NEW; do grep -ho 'testcase name="[^"]*"\|<testsuite name="[^"]*"' $(find "$WORK/run-gcov_named-$t/build/artifacts" -name '*junit*.xml'); done
