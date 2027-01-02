# OLD=<this branch> NEW=<prototype> WORK=<empty directory> bash 02_release_silent.sh
# Whole releases for the cases that 01 marks WRONG. Each passes before. Look for "undefined reference" with no "lack code".
. "$(dirname "$(realpath "$0")")/../review2/lib.sh"
LINES_MAX=8
both() { echo 'int uart_a_init(void); int uart_b_init(void); int main(void){ return uart_a_init() + uart_b_init(); }' > src/main.c; }
weak() { echo 'int uart_a_init(void); __attribute__((weak)) int uart_b_init(void){ return 9; } int main(void){ uart_a_init(); return uart_b_init(); }' > src/main.c; }
start() { mkdir -p common src/a src/b; for d in a b; do ln -s ../../common/uart.c src/$d/uart.c; done; sed -i "s/:include: .*/:include: ['inc']/" project.yml; }
cfg() { for d in a b; do echo "#define INIT uart_${d}_init" > "src/$d/cfg.h"; done; }
image() { for t in OLD NEW; do f=$(find "$WORK/run-$P-$t/build" -name '*.out' | head -1); [ -n "$f" ] && { "$f"; echo "   $t image returns $?"; }; done; }
project has_include; start; both
printf '#if __has_include("board_b.h")\n#define INIT uart_b_init\n#else\n#define INIT uart_a_init\n#endif\nint INIT(void){ return 0; }\n' > common/uart.c; touch src/b/board_b.h
go "__has_include" release
project has_include_weak; cp -a "$WORK/has_include/." .; weak; go "__has_include over a weak default" release; image
project split; start; both; cfg; printf '#include \\\n  "cfg.h"\nint INIT(void){ return 0; }\n' > common/uart.c; go "#include split by a backslash" release
project bom; start; both; cfg; printf '\xef\xbb\xbf#include "cfg.h"\nint INIT(void){ return 0; }\n' > common/uart.c; go "a BOM ahead of #include" release
project comment; start; both; cfg; printf '#include /* the board */ "cfg.h"\nint INIT(void){ return 0; }\n' > common/uart.c; go "a comment within the directive" release
project latin; start; both; n=$(printf 'cfg_\xe9.h'); for d in a b; do echo "#define INIT uart_${d}_init" > "src/$d/$n"; done; printf '#include "cfg_\xe9.h"\nint INIT(void){ return 0; }\n' > common/uart.c; go "a header's name in Latin-1" release
project import; start; both; cfg; printf '#import "cfg.h"\nint INIT(void){ return 0; }\n' > common/uart.c; go "#import" release
# No two objects differ here, and the image still does
project register; start; printf 'extern int drivers;\n__attribute__((constructor)) static void reg(void){ drivers++; }\n' > common/uart.c
echo 'int drivers; int main(void){ return drivers; }' > src/main.c; go "each object registers itself" release; image
# The names differ by __FILE__ alone
project file_macro; start; printf '#include <string.h>\nextern int found_b;\n__attribute__((constructor)) static void reg(void){ if (strstr(__FILE__, "/b/")) found_b = 1; }\n' > common/uart.c
echo 'int found_b; int main(void){ return found_b; }' > src/main.c; go "__FILE__" release; image
# Objects that are the same, and a warning
project untrue; mkdir -p src/drv src/app; printf '#include "uart.h"\nint uart(void){ return V; }\n' > src/drv/uart.c; echo '#define V 0' > src/drv/uart.h; ln -s ../drv/uart.c src/app/uart.c
echo 'int uart(void); int main(void){ return uart(); }' > src/main.c; go "a source with its own header, and a link to the source alone" release
project next; start; mkdir -p port; printf '#include_next <stdint.h>\n' > common/stdint.h; for d in a b; do ln -s ../../common/stdint.h src/$d/stdint.h; done
printf '#include "stdint.h"\nuint8_t uart(void){ return 0; }\n' > common/uart.c; echo 'int main(void){ return 0; }' > src/main.c; WIDTH=400 go "#include_next" release
