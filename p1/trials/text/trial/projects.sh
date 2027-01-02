#!/bin/bash
# Makes the symlink projects of step 3 below $1, one directory each.
set -e
R=$1; rm -rf "$R"; mkdir -p "$R"; cd "$R"
yml() { # yml <dir> [extra yaml on stdin]
cat > "$1/project.yml" <<Y
:project:
  :build_root: build
  :use_mocks: TRUE
  :use_test_preprocessor: :none
  :use_partials: FALSE
  :release_build: TRUE
:cmock:
  :mock_prefix: mock_
:extension:
  :executable: .out
${3:-}
:release_build:
  :output: app.out
:paths:
  :test: ['test/**']
  :source: [${2:-'src/**'}]
  :include: [${4:-'src/**'}]
Y
}
new() { mkdir -p $1/{test,src}; printf 'int main(void){return 0;}\n' > $1/src/main.c; yml $1 "${2:-'src/**'}" "${3:-}" "${4:-'src/**'}"; }
T='#include "unity.h"\nvoid setUp(void){} void tearDown(void){}\n'

# 1. two links to one test
new two_tests; mkdir -p two_tests/{shared,test/uart,test/spi}
printf "$T#include \"cfg.h\"\nvoid test_common(void){ TEST_ASSERT_EQUAL(WANT, WANT); }\n" > two_tests/shared/test_common.c
printf '#define WANT 1\n' > two_tests/src/cfg.h
ln -s ../../shared/test_common.c two_tests/test/uart/test_common.c
ln -s ../../shared/test_common.c two_tests/test/spi/test_common.c

# 1b. the same, where each link's own directory gives the test another header, as a file reached by two links does
new two_tests_differ; mkdir -p two_tests_differ/{shared,test/uart,test/spi}
printf "$T#include \"unit.h\"\nvoid test_unit(void){ TEST_ASSERT_EQUAL(1, UNIT); }\n" > two_tests_differ/shared/test_common.c
ln -s ../../shared/test_common.c two_tests_differ/test/uart/test_common.c
ln -s ../../shared/test_common.c two_tests_differ/test/spi/test_common.c
printf '#define UNIT 1\n' > two_tests_differ/test/uart/unit.h
printf '#define UNIT 1\n' > two_tests_differ/test/spi/unit.h

# 1d. the second link's own directory makes its test fail today
cp -a two_tests_differ two_tests_fail; printf '#define UNIT 2\n' > two_tests_fail/test/uart/unit.h

# 1c. two links with two names
new two_names; mkdir -p two_names/shared
printf "$T void test_one(void){ TEST_PASS(); }\n" > two_names/shared/body.c
ln -s ../shared/body.c two_names/test/test_uart.c
ln -s ../shared/body.c two_names/test/test_spi.c

# 2. two links to one source
new two_sources; mkdir -p two_sources/{shared,src/a,src/b}
printf '#include "config.h"\nint config(void){ return 7; }\n' > two_sources/shared/config.c
printf 'int config(void);\n' > two_sources/src/config.h
ln -s ../../shared/config.c two_sources/src/a/config.c
ln -s ../../shared/config.c two_sources/src/b/config.c
printf "$T#include \"config.h\"\nvoid test_config(void){ TEST_ASSERT_EQUAL(7, config()); }\n" > two_sources/test/test_config.c

# 2b. one driver body linked as two units, each configured by the header beside its link
new two_variants; mkdir -p two_variants/{shared,src/a,src/b}
printf '#include "uart_cfg.h"\nint UART_INIT(void){ return UART_ID; }\n' > two_variants/shared/uart.c
for d in a b; do n=1; [ $d = b ] && n=2
ln -s ../../shared/uart.c two_variants/src/$d/uart_$d.c
printf "#define UART_INIT uart_${d}_init\n#define UART_ID $n\n" > two_variants/src/$d/uart_cfg.h
printf "int uart_${d}_init(void);\n" > two_variants/src/$d/uart_$d.h; done
printf "$T#include \"uart_a.h\"\n#include \"uart_b.h\"\nvoid test_v(void){ TEST_ASSERT_EQUAL(1, uart_a_init()); TEST_ASSERT_EQUAL(2, uart_b_init()); }\n" > two_variants/test/test_v.c
printf 'int uart_a_init(void); int uart_b_init(void);\nint main(void){return uart_a_init()-uart_b_init();}\n' > two_variants/src/main.c

# 3. one header in two include directories, mocked from each
new two_headers; sed -i "s|:release_build: TRUE|:release_build: FALSE|" two_headers/project.yml; mkdir -p two_headers/{shared,src/a,src/b}
printf '#ifndef DRV_H\n#define DRV_H\nint drv(void);\n#endif\n' > two_headers/shared/drv.h
ln -s ../../shared/drv.h two_headers/src/a/drv.h
ln -s ../../shared/drv.h two_headers/src/b/drv.h
for d in a b; do
printf "$T#include \"$d/mock_drv.h\"\n#include \"use_$d.h\"\nvoid test_$d(void){ drv_ExpectAndReturn(3); TEST_ASSERT_EQUAL(3, use_$d()); }\n" > two_headers/test/test_$d.c
printf "int use_$d(void);\n" > two_headers/src/use_$d.h
printf "#include \"use_$d.h\"\n#include \"$d/drv.h\"\nint use_$d(void){ return drv(); }\n" > two_headers/src/use_$d.c
done

# 3b. the same header, whose own #include reaches another file beside each link. test_b mocks b's.
new headers_beside; sed -i "s|:release_build: TRUE|:release_build: FALSE|" headers_beside/project.yml; mkdir -p headers_beside/{shared,src/a,src/b}
printf '#include "types.h"\nval_t drv(val_t x);\n' > headers_beside/shared/drv.h
for d in a b; do ln -s ../../shared/drv.h headers_beside/src/$d/drv.h; done
printf '#pragma once\ntypedef unsigned char val_t;\n' > headers_beside/src/a/types.h
printf '#pragma once\ntypedef unsigned long val_t;\n#define ONLY_B 1\n' > headers_beside/src/b/types.h
printf '#include "b/drv.h"\nval_t use_b(void);\n' > headers_beside/src/use_b.h
printf '#include "use_b.h"\nval_t use_b(void){ return drv(70000ul) + ONLY_B; }\n' > headers_beside/src/use_b.c
printf "$T#include \"b/mock_drv.h\"\n#include \"use_b.h\"\nvoid test_b(void){ drv_ExpectAndReturn(70000ul,80000ul); TEST_ASSERT_TRUE(80001ul == use_b()); }\n" > headers_beside/test/test_b.c

# 4. a directory linked into two source roots, and a :source with the link's target
new dir_link "'src/**','lib/**','real/common'"; mkdir -p dir_link/{real/common,lib}
printf '#include "com.h"\nint com(void){ return 5; }\n' > dir_link/real/common/com.c
printf 'int com(void);\n' > dir_link/real/common/com.h
ln -s ../real/common dir_link/src/common; ln -s ../real/common dir_link/lib/common
printf "$T#include \"com.h\"\nvoid test_com(void){ TEST_ASSERT_EQUAL(5, com()); }\n" > dir_link/test/test_com.c
sed -i "s/:include: .*/:include: ['src\/**','lib\/**','real\/common']/" dir_link/project.yml

# 5. the build directory is a link, and the project is reached through one
cp -a dir_link plain_tmp; new build_link; mkdir -p build_link_target
ln -s ../build_link_target build_link/build
printf 'int one(void);\n' > build_link/src/one.h; printf '#include "one.h"\nint one(void){return 1;}\n' > build_link/src/one.c
printf "$T#include \"one.h\"\nvoid test_one(void){ TEST_ASSERT_EQUAL(1, one()); }\n" > build_link/test/test_one.c
rm -rf plain_tmp; mkdir away; cp -a build_link away/proj; rm away/proj/build; ln -s away/proj proj_link

# 6. a link to a file outside the project, and a dangling link
new outside; mkdir -p elsewhere
printf '#include "out.h"\nint out(void){return 9;}\n' > elsewhere/out.c; printf 'int out(void);\n' > outside/src/out.h
ln -s ../../elsewhere/out.c outside/src/out.c
printf "$T#include \"out.h\"\nvoid test_out(void){ TEST_ASSERT_EQUAL(9, out()); }\n" > outside/test/test_out.c
cp -a outside dangling; ln -s ../nowhere.c dangling/src/gone.c; ln -s ../nowhere_test.c dangling/test/test_gone.c

# 7. a test that is a link, beside the real file, both collected
new link_and_target "'src/**'"; 
printf "$T void test_it(void){ TEST_PASS(); }\n" > link_and_target/test/test_real.c
ln -s test_real.c link_and_target/test/test_alias.c

# 8. a source that is a link to a test file of the same project, and a test that is a link to a source
new src_is_test
printf "$T#include \"helper.h\"\nvoid test_it(void){ TEST_ASSERT_EQUAL(1,helper()); }\nint helper(void){return 1;}\n" > src_is_test/src/helper.c
printf 'int helper(void);\n' > src_is_test/src/helper.h
ln -s ../src/helper.c src_is_test/test/test_helper.c

# 9. one of two links subtracted by name
cp -a two_tests minus_link; printf "%s\n" ":files:" "  :test: ['-:test/uart/test_common.c']" >> minus_link/project.yml

# 10. a real test beside a link to it, where the link sorts first
new link_sorts_first; printf "$T void test_it(void){ TEST_PASS(); }\n" > link_sorts_first/test/test_zeta.c
ln -s test_zeta.c link_sorts_first/test/test_alpha.c
# 11. test:<name> of the link that the first one hides
cp -a two_names named_task
