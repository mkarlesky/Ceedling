export LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8; D=$1; shift
for v in "$@"; do n=${v%%=*}; C=${v#*=}; for kind in one_name two_names; do rm -rf $D; mkdir -p $D/{test,common,src/a,src/b}; cd $D
if [ $kind = two_names ]; then printf '#include "cfg.h"\nint INIT(void){return 0;}\n' > common/uart.c; echo '#define INIT uart_a_init' > src/a/cfg.h; echo '#define INIT uart_b_init' > src/b/cfg.h; printf 'int uart_a_init(void);int uart_b_init(void);\nint main(void){return uart_a_init()+uart_b_init();}\n' > src/main.c
else printf 'int uart_init(void){return 0;}\n' > common/uart.c; printf 'int uart_init(void);\nint main(void){return uart_init();}\n' > src/main.c; fi
ln -s ../../common/uart.c src/a/uart.c; ln -s ../../common/uart.c src/b/uart.c
printf ':project:\n  :build_root: build\n  :release_build: true\n:paths:\n  :test: [test]\n  :source: ["src/**"]\n  :include: [src]\n' > project.yml
ruby $C/bin/ceedling release > log 2>&1; x=$?; echo "$n release $kind | exit $x | $(grep -iE 'duplicate|undefined|_init' log | head -2 | cut -c1-120 | tr '\n' '~')"; done; done
