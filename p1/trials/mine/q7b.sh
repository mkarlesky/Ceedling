# q7b.sh <dir> name=<tree>...: each way a directive can write its path
export LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8; D=$1; shift
one() { rm -rf $D; mkdir -p $D/src/hal/drv $D/test $D/inc/my; cd $D; echo 'int u(void);' > inc/my/u.h; echo 'int u(void){return 1;}' > src/hal/drv/tuart.c; cp src/hal/drv/tuart.c 'src/my"u.c'
{ echo '#include "unity.h"'; echo '#include "u.h"'; printf '%s\n' "TEST_SOURCE_FILE(\"$1\")" "TEST_INCLUDE_PATH(\"$2\")"; printf 'void setUp(void){}\nvoid tearDown(void){}\nvoid test_a(void){TEST_ASSERT_EQUAL_INT(1,u());}\n'; } > test/test_a.c
printf ':project:\n  :build_root: build\n:paths:\n  :test: [test]\n  :source: ["src/**"]\n  :include: []\n' > project.yml
ruby $C/bin/ceedling test:all > log 2>&1; x=$?; echo "$n | $1 | $2 | exit $x | $(grep -E ':PASS|EXCEPTION|ERROR|error:|directive|warning:' log | grep -v Parsing | head -2 | cut -c1-210 | tr '\n' '~')"; }
for v in "$@"; do n=${v%%=*}; C=${v#*=}
one 'src/hal/drv/tuart.c' 'inc/my'; one 'src\hal\drv\tuart.c' 'inc\my'; one 'src\\hal\\drv\\tuart.c' 'inc\\my'; one 'src\hal/drv\\tuart.c' 'inc\my\\'; one 'src/hal/drv/tuart.c' 'inc\my\'; one 'src/my\"u.c' 'inc/my'; one ' src/hal/drv/tuart.c ' ' inc/my '; done
