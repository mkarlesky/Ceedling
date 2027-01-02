. "$(dirname "$(realpath "$0")")/lib.sh"
T='void setUp(void){} void tearDown(void){}'
project cpp; mkdir -p src/a src/b common; printf '#include "cfg.h"\nint get(int i){ int t[4]={0}; return t[N] + i; }\n' > common/uart.c; for d in a b; do ln -s ../../common/uart.c src/$d/uart.c; done; echo '#define N 1' > src/a/cfg.h; echo '#define N 9' > src/b/cfg.h
sed -i "s#:include: .*#:include: ['inc']#; s#stdout\]#stdout, cppcheck]#" project.yml
SHOW='error|Checking|arrayIndex|EXCEP|ERROR|WARN|uart' go "cppcheck:all over two boards" cppcheck:all &
project fff; printf 'int hw_read(void);\n' > inc/hw_uart.h; ln -s hw_uart.h inc/uart.h
for h in uart hw_uart; do printf '#include "unity.h"\n#include "fff.h"\n#include "mock_%s.h"\n%s\nvoid test_m(void){ hw_read_fake.return_val = 3; TEST_ASSERT_EQUAL(3, hw_read()); }\n' $h "$T" > test/test_$h.c; done
sed -i 's#stdout\]#stdout, fff]#' project.yml
go "FFF fakes by either name" test:all &
wait
project libs; mkdir -p real_lib; ln -s real_lib lib; echo 'int from_lib(void){ return 4; }' > /dev/null
( cd real_lib; echo 'int from_lib(void){ return 4; }' > l.c; gcc -c l.c; ar rcs libone.a l.o; ln -s libone.a libtwo.a; rm l.* )
printf '#include "unity.h"\nint from_lib(void);\n%s\nvoid test_m(void){ TEST_ASSERT_EQUAL(4, from_lib()); }\n' "$T" > test/test_l.c; echo 'int from_lib(void); int main(void){ return from_lib()-4; }' > src/main.c
sed -i "s#:plugins:#  :libraries: ['lib']\n:libraries:\n  :test: [two]\n  :release: [two]\n  :system: []\n:plugins:#" project.yml
go "a library by a link, in a linked directory" test:all release &
project asm; mkdir -p src/x; printf '.globl asm_get\nasm_get:\n movl $6, %%eax\n ret\n.section .note.GNU-stack,"",%%progbits\n' > src/impl.s; ln -s impl.s src/port.s
printf '#include "unity.h"\nTEST_SOURCE_FILE("port.s")\nint asm_get(void);\n%s\nvoid test_m(void){ TEST_ASSERT_EQUAL(6, asm_get()); }\n' "$T" > test/test_l.c; echo 'int asm_get(void); int main(void){ return asm_get()-6; }' > src/main.c
printf ':test_build:\n  :use_assembly: TRUE\n:release_build:\n  :use_assembly: TRUE\n' >> project.yml
go "assembly by a second name" test:all release &
wait
