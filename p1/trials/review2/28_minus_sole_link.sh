. "$(dirname "$(realpath "$0")")/lib.sh"
T='void setUp(void){} void tearDown(void){}'
# A `-:` entry for a source that is a link, and that has had no effect until now
project minus_sole; mkdir -p vendor/hal; echo 'int hal(void){ return 0; }' > vendor/hal/uart.c; ln -s ../vendor/hal/uart.c src/uart.c; echo 'int hal(void);' > src/uart.h
echo 'int hal(void); int main(void){ return hal(); }' > src/main.c; printf '#include "unity.h"\n#include "uart.h"\n%s\nvoid test_g(void){ TEST_ASSERT_EQUAL(0, hal()); }\n' "$T" > test/test_x.c
printf ":files:\n  :source: ['-:src/uart.c']\n" >> project.yml
go "-: of a link that the build needs, tests" test:all &
sleep 0.5; P=minus_sole_rel; cp -a "$WORK/minus_sole" "$WORK/$P"; go "the same, release" release &
wait
# The same support file linked twice under one name, and assembly support files
project support_same; mkdir -p test/support/x test/support/y common; sed -i "s#:test: .*#:test: ['test/**', '-:test/support/**']\n  :support: ['test/support/**']#" project.yml
printf '#include "nm.h"\nint NM(void){ return 5; }\n' > common/help.c; for d in x y; do ln -s ../../../common/help.c test/support/$d/help.c; echo "#define NM help_$d" > test/support/$d/nm.h; done
printf '#include "unity.h"\nint help_x(void);\n%s\nvoid test_g(void){ TEST_ASSERT_EQUAL(5, help_x()); }\n' "$T" > test/test_s.c
go "two support links of one name" test:all
