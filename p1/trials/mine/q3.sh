S=$1 W=$2
T='#include "unity.h"
void setUp(void){} void tearDown(void){}'
proj() { rm -rf $S/q3/$1; mkdir -p $S/q3/$1/{src,test}; cd $S/q3/$1; printf ":project:\n  :build_root: build\n  :use_mocks: true\n  :release_build: true\n:cmock:\n  :mock_prefix: mock_\n:paths:\n  :test: [test/**]\n  :source: ['src/**']\n  :include: ['src/**']\n" > project.yml; echo 'int main(void){return 0;}' > src/main.c; }
# A source reached by a link of another name, whose target sorts first
proj source_alias; printf 'int uart(void);\n' > src/uart.h; printf '#include "uart.h"\nint uart(void){return 1;}\n' > src/impl_uart.c; ln -s impl_uart.c src/uart.c; printf "$T\n#include \"uart.h\"\nvoid test_u(void){TEST_ASSERT_EQUAL_INT(1,uart());}\n" > test/test_uart.c
# The same project's release lists both names: duplicate symbols today
# A board's file linked into src/, same name
proj board_link; mkdir -p src/boards/stm32; printf 'int cfg(void);\n' > src/cfg.h; printf '#include "cfg.h"\n#include "local.h"\nint cfg(void){return LOCAL;}\n' > src/boards/stm32/cfg.c; echo '#define LOCAL 2' > src/boards/stm32/local.h; ln -s boards/stm32/cfg.c src/cfg.c; printf "$T\n#include \"cfg.h\"\nvoid test_c(void){TEST_ASSERT_EQUAL_INT(2,cfg());}\n" > test/test_cfg.c
# A public header that links to a versioned one, mocked by its public name
proj header_alias; mkdir -p src/api src/zapp; printf 'int radio(void);\n' > src/api/a_radio_v2.h; ln -s a_radio_v2.h src/api/radio.h; printf 'int app(void);\n' > src/zapp/app.h; printf '#include "app.h"\n#include "radio.h"\nint app(void){return radio();}\n' > src/zapp/app.c; printf "$T\n#include \"app.h\"\n#include \"mock_radio.h\"\nvoid test_a(void){radio_ExpectAndReturn(3);TEST_ASSERT_EQUAL_INT(3,app());}\n" > test/test_app.c
# A vendor's include directory of links, same names
proj vendor_include; mkdir -p src/lib/include src/lib/src; printf 'int lib(void);\n' > src/lib/src/lib.h; printf '#include "lib.h"\nint lib(void){return 4;}\n' > src/lib/src/lib.c; ln -s ../src/lib.h src/lib/include/lib.h; printf "$T\n#include \"lib.h\"\nvoid test_l(void){TEST_ASSERT_EQUAL_INT(4,lib());}\n" > test/test_lib.c
# One test by name, where its link is dropped
proj named_test; mkdir -p test/common; printf "$T\nvoid test_n(void){TEST_ASSERT_EQUAL_INT(1,1);}\n" > test/common/checks.c; ln -s common/checks.c test/test_a.c; ln -s common/checks.c test/test_b.c
for p in source_alias board_link header_alias vendor_include named_test; do for v in "two:$W/p1-ask:file" "one:$S/askreal:real"; do IFS=: read n c k <<< "$v"; cd $S/q3/$p; for t in test:all release $([ $p = named_test ] && echo test:test_b); do rm -rf build; PATHREF_KEY=$k BUNDLE_GEMFILE=$W/p1-plan/Gemfile ruby $c/bin/ceedling $t > log 2>&1; x=$?; echo "$p $n $t exit=$x $(grep -E ':PASS|:FAIL|EXCEPTION|Undefined sym|duplicate symbol|_uart|No such|Found no' log | head -3 | cut -c1-150 | tr '\n' '|')"; done; done; done
