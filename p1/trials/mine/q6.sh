# usage: q6.sh <work> <ceedling>
W=$1 C=$2; export LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8
mk() { d=$W/$1; rm -rf $d; mkdir -p $d/src/hal $d/test; cd $d; echo 'int uart(void);' > src/hal/uart.h; printf '#include "uart.h"\nint uart(void){return 1;}\n' > src/hal/uart.c; printf ':project:\n  :build_root: build\n:paths:\n  :test: [test]\n  :source: [%s]\n  :include: [%s]\n' "${2:-src/**}" "${3:-src/**}" > project.yml; printf '#include "unity.h"\n%s\nvoid setUp(void){}\nvoid tearDown(void){}\nvoid test_u(void){TEST_ASSERT_EQUAL_INT(1,uart());}\n' "$4" > test/test_it.c; }
go() { n=$1; shift; ruby $C/bin/ceedling "$@" > log 2>&1; echo "$n: exit $? $(grep -E ':PASS|fatal|EXCEPTION|ERROR' log | head -2 | cut -c1-170 | tr '\n' '|')"; }
mk inc "" "" '#include "hal\uart.h"'; sed -i.bak "s#include: \[src/\*\*\]#include: [src]#" project.yml; go '#include "hal\uart.h"' test:all
mk inc2 "" "" '#include "hal/uart.h"'; go '#include "hal/uart.h"' test:all
mk yml "'src\\hal'" "'src\\hal'" '#include "uart.h"'; go ":paths with 'src\\hal'" test:all
mk dir "" "" '#include "uart.h"
TEST_SOURCE_FILE("src\hal\uart.c")
TEST_INCLUDE_PATH("src\hal")'; go 'directives with single backslashes' test:all
mk opt "" "" '#include "uart.h"'; mkdir -p cfg; mv project.yml cfg/p.yml; go '--project=cfg\p.yml' '--project=cfg\p.yml' test:all
mk task "" "" '#include "uart.h"'; go 'test:test\test_it.c' 'test:test\test_it.c'
printf '#include "hal\\uart.h"\nint main(void){return 0;}\n' > $W/m.c; gcc -I $W/inc/src -c $W/m.c -o $W/m.o 2>&1 | head -3
printf '#define T(a)\nT("src\\drivers\\uart.c")\nconst char *p = "src\\drivers";\nint main(void){return 0;}\n' > $W/n.c; gcc -Wall -c $W/n.c -o $W/n.o 2>&1 | head -6
