#!/bin/bash
# skipped.sh   A directive in a block the compiler leaves out on this platform
. $(dirname $0)/lib.sh; cd $W
for pre in none all; do PRE=:$pre base s$pre; mkdir -p s$pre/win/drv; echo '#define Q 1' > s$pre/win/drv/q.h; tst s$pre '#ifdef _WIN32
TEST_INCLUDE_PATH("win\drv")
#endif
#include "a.h"' 'a()'; both s$pre test:all; done
