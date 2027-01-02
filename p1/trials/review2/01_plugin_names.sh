. "$(dirname "$(realpath "$0")")/lib.sh"
base() {
mkdir -p test/spi test/uart test/common plugins/mine/lib
cat > test/common/port_checks.inc <<'C'
#include "unity.h"
#include "cfg.h"
void setUp(void){} void tearDown(void){}
void test_cfg(void){ TEST_ASSERT_EQUAL(1, CFG); }
C
mv test/common/port_checks.inc inc/port_checks.c
ln -s ../../inc/port_checks.c test/spi/test_spi_port.c
ln -s ../../inc/port_checks.c test/uart/test_uart_port.c
echo '#define CFG 1' > test/spi/cfg.h; echo '#define CFG 1' > test/uart/cfg.h
cat > test/test_other.c <<'C'
#include "unity.h"
void setUp(void){} void tearDown(void){}
void test_o(void){ TEST_PASS(); }
C
sed -i 's/:enabled: .*/:enabled: [report_tests_pretty_stdout, mine]\n  :load_paths: [plugins]/' project.yml
}
plug() { cat > plugins/mine/lib/mine.rb <<R
require 'ceedling/plugins/plugin'
class Mine < Plugin
  def setup
    $1
  end
end
R
}
project plugin_reject; base
plug "@ceedling[:configurator].redefine_element( :collection_all_tests, COLLECTION_ALL_TESTS.reject { |t| t.include?( 'spi' ) } )"
go "plugin rejects spi" test:all
project plugin_minus; base
plug "@ceedling[:configurator].redefine_element( :collection_all_tests, COLLECTION_ALL_TESTS - ['test/uart/test_uart_port.c'] )"
go "plugin takes uart out with -" test:all
project plugin_select; base
plug "@ceedling[:configurator].redefine_element( :collection_all_tests, COLLECTION_ALL_TESTS.select { |t| t.include?( 'uart' ) } )"
go "plugin selects uart" test:all
