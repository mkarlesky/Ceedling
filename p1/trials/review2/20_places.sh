. "$(dirname "$(realpath "$0")")/lib.sh"
T='void setUp(void){} void tearDown(void){}'
# The source directory is an absolute link out of the project, its files are links again, and a header is found beside the target
project outside; rm -rf src "$WORK/out_sdk"; mkdir -p "$WORK/out_sdk/v1/drv" "$WORK/out_sdk/blobs"
echo 'int get(void){ return 3; }' > "$WORK/out_sdk/blobs/123.c"; echo 'int get(void);' > "$WORK/out_sdk/blobs/124.h"; ln -s ../../blobs/123.c "$WORK/out_sdk/v1/drv/uart.c"; ln -s ../../blobs/124.h "$WORK/out_sdk/v1/drv/uart.h"; ln -s "$WORK/out_sdk/v1" "$WORK/out_sdk/current"; ln -s "$WORK/out_sdk/current" src
printf '#include "unity.h"\n#include "uart.h"\n%s\nvoid test_g(void){ TEST_ASSERT_EQUAL(3, get()); }\n' "$T" > test/test_uart.c
printf '#include "unity.h"\n#include "mock_uart.h"\n%s\nvoid test_g(void){ get_ExpectAndReturn(4); TEST_ASSERT_EQUAL(4, get()); }\n' "$T" > test/test_user.c
go "a store of files outside the project" test:all &
# Every file of the project is one link into a store, as Nix, Bazel and Stow make them
project farm; mkdir store; printf '#include "a.h"\n#include "b.h"\nint a(void){ return b()+1; }\n' > store/1; echo 'int a(void);' > store/2; echo 'int b(void);' > store/3; echo 'int b(void){ return 1; }' > store/4
printf '#include "unity.h"\n#include "a.h"\n#include "mock_b.h"\n%s\nvoid test_g(void){ b_ExpectAndReturn(4); TEST_ASSERT_EQUAL(5, a()); }\n' "$T" > store/5
ln -s ../store/1 src/a.c; ln -s ../store/2 src/a.h; ln -s ../store/3 src/b.h; ln -s ../store/4 src/b.c; ln -s ../store/5 test/test_a.c; sed -i 's/:none/:all/' project.yml
go "a farm of links" test:all &
# Two empty placeholder sources are links to one file, and two headers are too
project stubs; echo '/* nothing */' > src/stub.c; ln -s stub.c src/port_a.c; ln -s stub.c src/port_b.c; printf '#include "port_a.h"\n#include "port_b.h"\nint main(void){return 0;}\n' > src/main.c; echo '#define X 1' > inc/port_a.h; ln -s port_a.h inc/port_b.h
printf '#include "unity.h"\n#include "port_a.h"\n#include "port_b.h"\n%s\nvoid test_g(void){ TEST_ASSERT_EQUAL(1, X); }\n' "$T" > test/test_p.c
go "stubs that are one file" test:all release &
wait
