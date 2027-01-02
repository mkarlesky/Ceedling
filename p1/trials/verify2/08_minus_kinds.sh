# OLD=<this branch> NEW=<prototype> WORK=<empty directory> bash 08_minus_kinds.sh
# Row 12 of "What stops or changes" speaks of :files :source alone. A -: entry that names a link, in the other lists.
. "$(dirname "$(realpath "$0")")/../review2/lib.sh"
QUIET2=1; SHOW='EXCEPTION|undefined|TESTED|PASSED|FAILED:|NOTICE: This|Compiling|No such|Expected'
T='void setUp(void){} void tearDown(void){}'
t() { printf '#include "unity.h"\n%s\n%s\nvoid test_g(void){ TEST_ASSERT_EQUAL(1, get()); }\n' "$1" "$T" > test/test_x.c; }
project m_test; mkdir ven; t 'int get(void);'; echo 'int get(void){ return 1; }' > src/get.c; sed -i '2i TEST_SOURCE_FILE("get.c")' test/test_x.c; mv test/test_x.c ven/x.c; ln -s ../ven/x.c test/test_x.c
printf ":files:\n  :test: ['-:test/test_x.c']\n" >> project.yml; go ":test, one link, test:test_x" test:test_x &
project m_support; mkdir -p ven test/support; echo 'int get(void){ return 1; }' > ven/get.c; ln -s ../../ven/get.c test/support/get.c; t 'int get(void);'; sed -i "s/:source: /:support: ['test\/support']\n  :source: /" project.yml
printf ":files:\n  :support: ['-:test/support/get.c']\n" >> project.yml; go ":support, test:all" test:all
project m_mock; mkdir -p ven; echo 'int get(void);' > ven/get.h; ln -s ../ven/get.h inc/get.h; printf '#include "unity.h"\n#include "mock_get.h"\n%s\nvoid test_g(void){ get_ExpectAndReturn(1); TEST_ASSERT_EQUAL(1, get()); }\n' "$T" > test/test_x.c
printf ":files:\n  :include: ['-:inc/get.h']\n" >> project.yml; go ":include, a mock of the header" test:all
# The link and its target are both listed, and the entry names the link
project m_both; echo 'int get(void){ return 1; }' > src/impl_get.c; ln -s impl_get.c src/get.c; echo 'int get(void);' > src/get.h; t '#include "get.h"'; printf ":files:\n  :source: ['-:src/get.c']\n" >> project.yml; go ":source, where link and target are listed" test:all
wait
