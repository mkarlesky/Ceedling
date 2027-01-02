. "$(dirname "$(realpath "$0")")/lib.sh"
T='void setUp(void){} void tearDown(void){}'
base() { mkdir -p src/drv inc/my; echo 'int get(void){ return 1; }' > src/drv/uart.c; cp src/drv/uart.c 'src/drv/my"port.c'; sed -i "s#:include: .*#:include: ['inc']#" project.yml; printf '#include "unity.h"\n%s\nint get(void);\n%s\nvoid test_g(void){ TEST_ASSERT_EQUAL(1, get()); }\n' "$1" "$T" > test/test_d.c; }
SHOW='EXCEPTION|PASSED|FAILED:|ERROR|holds|Rename|error:'
project q1; base 'TEST_SOURCE_FILE("drv/my\"port.c")'; go "an escaped quote" test:all &
sleep 0.3; project q2; base "$(printf 'TEST_SOURCE_FILE("drv/uart.c")\n#ifdef _WIN32\nTEST_INCLUDE_PATH("inc\\"my")\n#endif')"; go "an escaped quote in a block that is off" test:all &
sleep 0.3; project q3; base "$(printf 'TEST_SOURCE_FILE("drv/uart.c")\nTEST_INCLUDE_PATH("inc\\my\\")')"; go "text that ends in a backslash" test:all &
wait
project cpp; mkdir -p src/a src/b common; printf '#include "cfg.h"\nint get(int i){ int t[4]={0}; return t[N] + i; }\n' > common/uart.c; for d in a b; do ln -s ../../common/uart.c src/$d/uart.c; done; echo '#define N 1' > src/a/cfg.h; echo '#define N 9' > src/b/cfg.h
sed -i "s#:include: .*#:include: ['inc']#; s#stdout\]#stdout, cppcheck]#" project.yml; printf ':cppcheck:\n  :reports: [text]\n' >> project.yml
SHOW='arrayIndex|EXCEP|ERROR|WARN|uart' go "cppcheck:all over two boards" cppcheck:all
for t in OLD NEW; do echo "$t $(grep -rhc 'out of bounds' "$WORK/run-cpp-$t/build/artifacts" | paste -sd+) findings"; done
