. "$(dirname "$(realpath "$0")")/lib.sh"
# A test file that is a link to a source of the release, as an on-target self test
project src_is_test
cat > src/selftest_crc.c <<'C'
#ifdef TEST
#include "unity.h"
void setUp(void){} void tearDown(void){}
void test_crc(void){ TEST_PASS(); }
#endif
int selftest_crc(void){ return 0; }
C
echo 'int selftest_crc(void); int main(void){ return selftest_crc(); }' > src/main.c
ln -s ../src/selftest_crc.c test/test_crc.c
printf ':defines:\n  :test: [TEST]\n' >> project.yml
go "release source that a test links to" test:all release
