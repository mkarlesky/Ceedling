. "$(dirname "$(realpath "$0")")/lib.sh"
# Both boards linked into one image, for the two cases 03 shows without a warning
both() { echo 'int uart_a_init(void); int uart_b_init(void); int main(void){ return uart_a_init() + uart_b_init(); }' > src/main.c; }
start() { mkdir -p common src/a src/b; for d in a b; do ln -s ../../common/uart.c src/$d/uart.c; done; sed -i "s/:include: .*/:include: ['inc']/" project.yml; }
project loss_nested; start; both
printf '#include "uart_priv.h"\nint INIT(void){ return 0; }\n' > common/uart.c; echo '#include "cfg.h"' > common/uart_priv.h
for d in a b; do ln -s ../../common/uart_priv.h src/$d/uart_priv.h; echo "#define INIT uart_${d}_init" > src/$d/cfg.h; done
go "cfg.h through a linked header" release
project loss_default; start; both
printf '#include "cfg.h"\nint INIT(void){ return 0; }\n' > common/uart.c
echo '#define INIT uart_a_init' > inc/cfg.h; echo '#define INIT uart_b_init' > src/b/cfg.h
go "cfg.h beside one link, -I for the other" release
project loss_weak; cp -a "$WORK/loss_default/." .
echo 'int uart_a_init(void); __attribute__((weak)) int uart_b_init(void){ return 9; } int main(void){ uart_a_init(); return uart_b_init(); }' > src/main.c
go "the same over a weak default" release
for t in OLD NEW; do f=$(find "$WORK/run-loss_weak-$t/build" -name '*.out' | head -1); "$f"; echo "$t image returns $?"; done
project loss_angle; start; both
printf '#include CFG\nint INIT(void){ return 0; }\n' > common/uart.c; for d in a b; do echo "#define INIT uart_${d}_init" > src/$d/cfg.h; done
printf ":flags:\n  :release:\n    :compile: ['-DCFG=\\\\\"cfg.h\\\\\"']\n" >> project.yml
go "#include by a macro" release
project loss_asm; mkdir -p src/a src/b common
printf '#include "cfg.h"\n.globl NAME\nNAME:\n ret\n.section .note.GNU-stack,"",%%progbits\n' > common/vec.S; for d in a b; do ln -s ../../common/vec.S src/$d/vec.S; echo "#define NAME vec_$d" > src/$d/cfg.h; done
echo 'void vec_a(void); void vec_b(void); int main(void){ vec_a(); vec_b(); return 0; }' > src/main.c
printf ':release_build:\n  :use_assembly: TRUE\n:extension:\n  :assembly: .S\n' >> project.yml
go "assembly files" release
