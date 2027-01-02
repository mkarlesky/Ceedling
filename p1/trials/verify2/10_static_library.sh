# OLD=<this branch> NEW=<prototype> WORK=<empty directory> bash 10_static_library.sh
# A release that makes a static library. `ar` never complains of a symbol that is missing or doubled, so nothing but the warning can tell.
. "$(dirname "$(realpath "$0")")/../review2/lib.sh"
QUIET2=1; SHOW='EXCEPTION|undefined|lack code|HOW THIS'
lib() { mkdir -p common src/a src/b; for d in a b; do ln -s ../../common/uart.c src/$d/uart.c; done; printf ':release_build:\n  :output: libdrv.a\n' >> project.yml; }
syms() { for t in OLD NEW; do f=$(find "$WORK/run-$P-$t/build" -name 'libdrv.a' | head -1); echo "   $t library defines: $(nm "$f" 2>/dev/null | awk '$2=="T"{print $3}' | sort | tr '\n' ' ')"; done; }
( project lib_has_include; lib; sed -i "s/:include: .*/:include: ['inc']/" project.yml; printf '#if __has_include("board_b.h")\nint uart_b_init(void){ return 0; }\n#else\nint uart_a_init(void){ return 0; }\n#endif\n' > common/uart.c; touch src/b/board_b.h
go "a library, __has_include" release; syms )
( project lib_bom; lib; sed -i "s/:include: .*/:include: ['inc']/" project.yml; printf '\xef\xbb\xbf#include "cfg.h"\nint INIT(void){ return 0; }\n' > common/uart.c; for d in a b; do echo "#define INIT uart_${d}_init" > src/$d/cfg.h; done
go "a library, a byte order mark" release; syms )
( project lib_untrue; mkdir -p src/drv src/app; printf '#include "uart.h"\nint uart(void){ return V; }\n' > src/drv/uart.c; echo '#define V 0' > src/drv/uart.h; ln -s ../drv/uart.c src/app/uart.c; printf ':release_build:\n  :output: libdrv.a\n' >> project.yml
go "a library, and a link to a source beside its header" release; syms; for t in OLD; do cmp "$WORK"/run-lib_untrue-$t/build/release/out/src/{app,drv}/uart.o && echo "   the two objects of $t are the same"; done )
