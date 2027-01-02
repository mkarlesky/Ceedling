. "$(dirname "$(realpath "$0")")/lib.sh"
T='void setUp(void){} void tearDown(void){}'
project dir; mkdir -p src/drv inc/my; echo 'int get(void){ return 1; }' > src/drv/uart.c; echo '#define V 1' > inc/my/v.h
sed -i "s#:include: .*#:include: ['inc']#" project.yml
i=0; while IFS= read -r line; do i=$((i+1)); printf '#include "unity.h"\n%s\nint get(void);\n%s\nvoid test_g(void){ TEST_ASSERT_EQUAL(1, get()); }\n' "$line" "$T" > dir.$i.c; done <<'L'
TEST_SOURCE_FILE("drv\uart.c")
TEST_SOURCE_FILE("drv\\uart.c")
TEST_SOURCE_FILE("drv\/uart.c")
TEST_SOURCE_FILE(" drv/uart.c ")
TEST_SOURCE_FILE(  "drv/uart.c"  ) TEST_INCLUDE_PATH("inc\\my\\")
TEST_SOURCE_FILE("drv/uart.c") TEST_INCLUDE_PATH("inc\my\\")
TEST_SOURCE_FILE(".\drv\uart.c")
TEST_SOURCE_FILE("drv\\\\uart.c")
TEST_SOURCE_FILE("drv/uart.c") // was TEST_SOURCE_FILE("drv\"x.c")
TEST_SOURCE_FILE("drv/uart.c") TEST_ASSERT_CHECK("TEST_SOURCE_FILE(\"x\")")
L
for n in $(seq $i); do for pp in none all; do ( P=dir_${n}_$pp; rm -rf "$WORK/$P"; cp -a "$WORK/dir" "$WORK/$P"; cd "$WORK/$P"; sed -n 2p dir.$n.c; sed -i 's/TEST_ASSERT_CHECK(.*)$/static const char* s = "TEST_SOURCE_FILE(\\"x\\")";/' dir.$n.c; cp dir.$n.c test/test_d.c; rm dir.*.c; sed -i "s/:none/:$pp/" project.yml; SHOW='EXCEPTION|PASSED|FAILED:|ERROR|holds' go "$n $pp" test:all ); done; done
