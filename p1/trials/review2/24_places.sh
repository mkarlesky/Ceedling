. "$(dirname "$(realpath "$0")")/lib.sh"
T='void setUp(void){} void tearDown(void){}'
# A link that the user points at another version between two builds, both versions with the same old date
project retarget; mkdir -p v1 v2; for v in 1 2; do echo "int get(void){ return $v; }" > v$v/uart.c; echo 'int get(void);' > v$v/uart.h; touch -d '2020-01-01' v$v/*; done; ln -s v1 current; ln -s ../v1/uart.c src/one.c; sed -i 's/get/one/' v1/uart.c
rm v1/uart.c; echo 'int get(void){ return 1; }' > v1/uart.c; touch -d 2020-01-01 v1/uart.c; rm src/one.c
sed -i "s#:source: .*#:source: ['src/**', 'current']#; s#:include: .*#:include: ['inc', 'current']#" project.yml
printf '#include "unity.h"\n#include "uart.h"\n%s\nvoid test_g(void){ TEST_ASSERT_EQUAL(1, get()); }\n' "$T" > test/test_uart.c
go "before the link moves" test:all
for t in OLD NEW; do ( cd "$WORK/run-retarget-$t"; ln -sfn v2 current; bundle exec ruby "${!t}/bin/ceedling" test:all > out.3 2>&1; echo "== after the link moves, the test must fail | $t | exit $?"; grep -E 'TESTED|PASSED|FAILED:|Compiling.*uart' out.3 ); done
# A file link moved the same way
project refile; mkdir -p v1 v2; for v in 1 2; do echo "int get(void){ return $v; }" > v$v/uart.c; touch -d '2020-01-01' v$v/*; done; ln -s ../v1/uart.c src/uart.c; echo 'int get(void);' > src/uart.h; cp "$WORK/retarget/test/test_uart.c" test/
go "before the file link moves" test:all
for t in OLD NEW; do ( cd "$WORK/run-refile-$t"; ln -sfn ../v2/uart.c src/uart.c; bundle exec ruby "${!t}/bin/ceedling" test:all > out.3 2>&1; echo "== after the file link moves, the test must fail | $t | exit $?"; grep -E 'TESTED|PASSED|FAILED:|Compiling.*uart' out.3 ); done
# A link back to its own directory, and one up to the project
project loop; ln -s . src/self; ln -s .. src/up; echo 'int get(void){ return 1; }' > src/uart.c; echo 'int get(void);' > src/uart.h; cp "$WORK/retarget/test/test_uart.c" test/
go "links that loop" test:all
# The project opened through a link, with absolute entries spelled through it
project viewed; echo 'int get(void){ return 1; }' > src/uart.c; echo 'int get(void);' > src/uart.h; cp "$WORK/retarget/test/test_uart.c" test/
for t in OLD NEW; do cp -a . "$WORK/real-$t"; ln -sfn "$WORK/real-$t" "$WORK/view-$t"; ( cd "$WORK/view-$t"; sed -i "s#'src/\*\*'#'$WORK/view-$t/src/**'#g" project.yml; for n in 1 2; do bundle exec ruby "${!t}/bin/ceedling" test:all release:compile:uart.c > out.$n 2>&1; echo "== the project through a link | $t run $n | exit $?"; grep -E 'PASSED|Compiling.*uart|EXCEP' out.$n; done ); done
