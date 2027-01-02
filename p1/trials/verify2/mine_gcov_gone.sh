# OLD=<this branch> NEW=<prototype> WORK=<empty directory> bash mine_gcov_gone.sh
# Two tests of their own files. One is taken out by a `-:` entry after it ran under gcov. Do its numbers stay?
. "$(dirname "$(realpath "$0")")/../review2/lib.sh"
project gone; mkdir -p test/a test/b src
sed -i "s/report_tests_pretty_stdout/report_tests_pretty_stdout, gcov/; \$a :gcov:\n  :reports: [Text]" project.yml
printf 'int drv(void);\n' > src/drv.h; printf '#include "drv.h"\nint drv(void){ return 1; }\n' > src/drv.c
for d in a b; do printf '#include "unity.h"\n#include "drv.h"\nvoid setUp(void){} void tearDown(void){}\nvoid test_g(void){ TEST_ASSERT_EQUAL(1, drv()); }\n' > test/$d/test_$d.c; done
cd "$WORK/gone"; C="bundle exec ruby $OLD/bin/ceedling"
$C gcov:all | grep TESTED; cat build/artifacts/gcov/gcovr/coverage.txt | grep drv
printf ':files:\n  :test: ["-:test/b/test_b.c"]\n' >> project.yml; sleep 1; printf '#include "drv.h"\n\nint unused(void){ return 7; }\n\nint drv(void){ return 1; }\n' > src/drv.c
$C gcov:all | grep TESTED; cat build/artifacts/gcov/gcovr/coverage.txt | grep drv
echo "-- after clobber"; $C clobber gcov:all | grep TESTED; grep drv build/artifacts/gcov/gcovr/coverage.txt
