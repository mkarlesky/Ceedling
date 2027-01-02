#!/bin/bash
# shortest.sh   The report's projects, each in its smallest form
. $(dirname $0)/lib.sh; cd $W; export CUT=400
H='#include "port.h"'
# A. a directive through a link and back
base A; mkdir -p A/vendor/port/inc A/shared/sdk-2.1; ln -s ../shared/sdk-2.1 A/vendor/sdk; echo '#define PORT "vendor_port"' > A/vendor/port/inc/port.h
tst A "TEST_INCLUDE_PATH(\"vendor/sdk/../port/inc\")
$H" PORT
# B. the same through :paths, where the kernel's place exists too
base B "inc,vendor/sdk/../port/inc"; cp -a A/vendor A/shared B/; mkdir -p B/shared/port/inc; echo '#define PORT "shared_port"' > B/shared/port/inc/port.h; tst B "$H" PORT
# C. a directory named for a chip
base C; mkdir -p C/hal/x86; echo '#define PORT "x86"' > C/hal/x86/port.h; tst C "TEST_INCLUDE_PATH(\"hal\\x86\")
$H" PORT
# D. an escape that names another file, and nothing says so
base D; echo 'const char* port(void){return "x41";}' > 'D/src/x41.c'; echo 'const char* port(void){return "A";}' > D/src/A.c; echo 'const char* port(void);' > D/inc/port.h
tst D "TEST_SOURCE_FILE(\"src/\\x41.c\")
$H" 'port()'
# E. a header reached through a link and back, with a preprocessed test
PRE=:all base E; mkdir -p E/real/sub E/real/w; ln -s ../real/sub E/test/lnk; echo '#define PORT "real_w"' > E/real/w/port.h; tst E '#include "lnk/../w/port.h"' PORT
grep -H TEST_ C/test/test_a.c D/test/test_a.c
for p in A B C D E; do both $p test:all; done
