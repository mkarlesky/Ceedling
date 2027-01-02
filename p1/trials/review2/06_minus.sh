. "$(dirname "$(realpath "$0")")/lib.sh"
T='void setUp(void){} void tearDown(void){}'
# A release that names the file to leave out, and keeps a link to it
project minus_target
printf 'int impl_get(void){ return 0; }\n' > src/impl_uart.c; ln -s impl_uart.c src/uart.c
echo 'int impl_get(void); int main(void){ return impl_get(); }' > src/main.c
printf ":files:\n  :source: ['-:src/impl_uart.c']\n" >> project.yml
go "-: names the target" release
project minus_link_rel; cp -a "$WORK/minus_target/." .; sed -i "s#-:src/impl_uart.c#-:src/uart.c#" project.yml
go "-: names the link" release
# -: names the file outside the collected directories that both links lead to
project minus_outside; mkdir -p common test/a test/b
printf '#include "unity.h"\n%s\nvoid test_g(void){ TEST_PASS(); }\n' "$T" > common/port.c
ln -s ../../common/port.c test/a/test_a.c; ln -s ../../common/port.c test/b/test_b.c
printf ":files:\n  :test: ['-:common/port.c']\n" >> project.yml
go "-: names the common target" test:all
# -: by a glob, and +: of a link whose target is listed
project minus_glob; cp -a "$WORK/minus_outside/." .; sed -i "s#-:common/port.c#-:test/a/*.c#" project.yml
go "-: glob over one link" test:all
project plus_link; mkdir -p extra
printf '#include "cfg.h"\nint uart(void){ return V; }\n' > src/uart.c; echo '#define V 1' > src/cfg.h
ln -s ../src/uart.c extra/uart_x.c; echo '#define V 2' > extra/cfg.h
printf '#include "unity.h"\nint uart(void);\nTEST_SOURCE_FILE("extra/uart_x.c")\n%s\nvoid test_g(void){ TEST_ASSERT_EQUAL(2, uart()); }\n' "$T" > test/test_x.c
printf ":files:\n  :source: ['+:extra/uart_x.c']\n" >> project.yml
go "+: of a link to a listed file" test:all
