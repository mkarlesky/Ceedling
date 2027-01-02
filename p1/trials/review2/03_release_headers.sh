. "$(dirname "$(realpath "$0")")/lib.sh"
board() { # function name by folder
mkdir -p common src/a src/b
ln -s ../../common/uart.c src/a/uart.c; ln -s ../../common/uart.c src/b/uart.c
sed -i "s/:include: .*/:include: ['inc']/" project.yml
}
# the quoted include is itself one linked header, and it reads the cfg.h beside it
project rel_nested; board
printf '#include "uart_priv.h"\nint INIT(void){ return 0; }\n' > common/uart.c
echo '#include "cfg.h"' > common/uart_priv.h
for d in a b; do ln -s ../../common/uart_priv.h src/$d/uart_priv.h; echo "#define INIT uart_${d}_init" > src/$d/cfg.h; done
echo 'int uart_a_init(void); int main(void){ return uart_a_init(); }' > src/main.c
go "nested linked header" release
# one board has a cfg.h of its own, and the other takes inc/cfg.h from -I
project rel_default; board
printf '#include "cfg.h"\nint INIT(void){ return 0; }\n' > common/uart.c
echo '#define INIT uart_default_init' > inc/cfg.h; echo '#define INIT uart_b_init' > src/b/cfg.h
echo 'int uart_default_init(void); int main(void){ return uart_default_init(); }' > src/main.c
go "one cfg.h beside, one from -I" release
