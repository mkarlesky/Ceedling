. "$(dirname "$(realpath "$0")")/lib.sh"
T='void setUp(void){} void tearDown(void){}'
# Linux keeps letter case: two modules that differ by it alone, and a link that differs by it
project twins; echo 'int a(void){return 1;}' > src/foo.c; echo 'int a(void);' > src/foo.h; echo 'int b(void){return 2;}' > src/Foo.c; echo 'int b(void);' > src/Foo.h
printf '#include "unity.h"\n#include "foo.h"\n%s\nvoid test_g(void){ TEST_ASSERT_EQUAL(1, a()); }\n' "$T" > test/test_foo.c; printf '#include "unity.h"\n#include "Foo.h"\n%s\nvoid test_g(void){ TEST_ASSERT_EQUAL(2, b()); }\n' "$T" > test/test_Foo.c
go "foo.c beside Foo.c" test:all &
sleep 0.5
project case_link; echo 'int a(void){return 1;}' > src/foo.c; echo 'int a(void);' > src/foo.h; ln -s foo.h src/FOO.H; printf '#include "unity.h"\n#include "FOO.H"\nTEST_SOURCE_FILE("foo.c")\n%s\nvoid test_g(void){ TEST_ASSERT_EQUAL(1, a()); }\n' "$T" > test/test_x.c; printf ':extension:\n  :header: [.h, .H]\n  :source: [.c, .C]\n' >> project.yml
go "FOO.H links to foo.h" test:all &
sleep 0.5
project case_slip; echo 'int a(void){return 1;}' > src/uart.c; echo 'int a(void);' > src/uart.h; printf '#include "unity.h"\n#include "Uart.h"\n%s\nvoid test_g(void){ TEST_ASSERT_EQUAL(1, a()); }\n' "$T" > test/test_x.c
go "Uart.h for uart.h" test:all &
wait
# A dependency fetched from a directory of links, whose source is a link to a file the project lists too
project deps; mkdir -p up/inc up/src; echo 'int shared(void){ return 5; }' > src/shared.c; echo 'int shared(void);' > up/inc/shared.h; ln -s ../../src/shared.c up/src/shared_dep.c; ln -s ../src/shared_dep.c up/inc/again.c
printf '#include "unity.h"\n#include "shared.h"\n%s\nvoid test_g(void){ TEST_ASSERT_EQUAL(5, shared()); }\n' "$T" > test/test_x.c; echo 'int shared(void); int main(void){return shared()-5;}' > src/main.c
sed -i 's#stdout\]#stdout, dependencies]#' project.yml; printf ":dependencies:\n  :deps:\n    - :name: up\n      :paths:\n        :source: up\n        :build: up\n        :artifact: up\n      :fetch:\n        :method: :none\n      :artifacts:\n        :includes: [inc/shared.h]\n        :source: ['src/**']\n" >> project.yml
go "a dependency's source is a link to the project's" test:all release &
wait
