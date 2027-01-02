# OLD=<this branch> NEW=<prototype> WORK=<empty directory> bash 11_own_task_all.sh
# A plugin's own task that hands the invoker both links, as COLLECTION_ALL_TESTS and as an Array in another order.
. "$(dirname "$(realpath "$0")")/../review2/lib.sh"
QUIET2=1; SHOW='TESTED|EXCEPTION|leaves out|Running'
T='void setUp(void){} void tearDown(void){}'
project own; mkdir -p common test/spi test/uart plugins/mine/lib; printf '#include "unity.h"\n%s\nvoid test_c(void){ TEST_PASS(); }\n' "$T" > common/port.c
for d in spi uart; do ln -s ../../common/port.c test/$d/test_${d}_port.c; done
printf "require 'ceedling/plugins/plugin'\nclass Mine < Plugin; end\n" > plugins/mine/lib/mine.rb; sed -i 's#stdout\]#stdout, mine]\n  :load_paths: [plugins]#' project.yml
cat > plugins/mine/mine.rake <<'R'
namespace :mine do
  task( all: [:prepare] ) { @ceedling[:test_invoker].setup_and_invoke( tests: COLLECTION_ALL_TESTS ) }
  task( back: [:prepare] ) { @ceedling[:test_invoker].setup_and_invoke( tests: Dir['test/**/test_*.c'].sort.reverse ) }
end
R
go "a plugin's task over the collection" mine:all
go "a plugin's task over an Array, last first" mine:back
