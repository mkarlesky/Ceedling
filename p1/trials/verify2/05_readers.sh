# OLD=<this branch> NEW=<prototype> WORK=<empty directory> bash 05_readers.sh
# ONLY=<project name> runs one alone.
# What else reads a list with two links side by side. Prints a diff of whole outputs, before against after.
. "$(dirname "$(realpath "$0")")/../review2/lib.sh"
T='void setUp(void){} void tearDown(void){}'
clean() { sed -E "s#run-[a-z_0-9]+-(OLD|NEW)#run#g; s#$OLD|$NEW#TREE#g; s/[0-9]+\.[0-9]+ (ms|seconds)|[0-9]+ ms/TIME/g" "$1" | grep -vE 'TIME|^-+$|use_backtrace'; }
# seq <label> <step>…   each step is run by `sh -c` with $C for ceedling, in one copy of the project for each tree
seq_() { local label=$1; shift; [ -z "$ONLY" ] || [ "$ONLY" = "$P" ] || return 0
  for t in OLD NEW; do ( rm -rf "$WORK/run-$P-$t"; cp -a "$WORK/$P" "$WORK/run-$P-$t"; cd "$WORK/run-$P-$t" || exit 1; export C="timeout 180 bundle exec ruby ${!t}/bin/ceedling"
    : > out.all; for s in "$@"; do echo "\$ $s" >> out.all; sh -c "$s" >> out.all 2>&1; echo "exit $?" >> out.all; done ) & done; wait
  echo "== $label"; diff <(clean "$WORK/run-$P-OLD/out.all") <(clean "$WORK/run-$P-NEW/out.all") | grep -E '^[<>]' | cut -c1-210 | head -${MAX:-24} || true; echo "   ($(wc -l < "$WORK/run-$P-OLD/out.all") lines before, $(wc -l < "$WORK/run-$P-NEW/out.all") after)"; }
base() { mkdir -p common test/{a,b} src/{a,b}; printf '#include "unity.h"\n#include "drv.h"\n%s\nvoid test_g(void){ TEST_ASSERT_EQUAL(1, drv()); }\n' "$T" > common/port.c
  for d in a b; do ln -s ../../common/port.c test/$d/test_$d.c; ln -s ../../common/uart.c src/$d/uart.c; ln -s ../../common/uart.h src/$d/uart.h; done
  echo 'int uart(void);' > common/uart.h; printf '#include "uart.h"\nint uart(void){ return 1; }\n' > common/uart.c; echo 'int drv(void);' > src/drv.h; printf '#include "drv.h"\nint drv(void){ return 1; }\n' > src/drv.c
  sed -i 's/pretty_stdout\]/pretty_stdout, gcov, cppcheck, module_generator]/' project.yml; printf ':gcov:\n  :reports: [HtmlBasic, Text]\n  :summaries: TRUE\n' >> project.yml; }
project lists; base; seq_ "the listing tasks" '$C files:test' '$C files:source' '$C files:header' '$C files:support' '$C files:assembly' '$C paths:test' '$C paths:source' '$C paths:include' '$C environment'
project dirlists; base; mkdir -p real; echo 'int r;' > real/r.c; echo > real/r.h; ln -s ../real src/lnk; ln -s ../real src/lnk2; ln -s src srclnk; sed -i "s#:source: .*#:source: ['src/**', 'srclnk', 'src/lnk', 'src/lnk2', 'real']#" project.yml; seq_ "the same with linked directories" '$C files:source' '$C files:header' '$C paths:source' '$C paths:include'
project summary; base; seq_ "summary, after a run of each" '$C test:all' '$C summary' '$C test:test_b' '$C summary'
project stale; base
# test_b is run by name and fails. The code is mended, and test:all passes
seq_ "summary, after a failure of test_b is mended" 'sed -i "s/return 1/return 2/" src/drv.c' '$C test:test_b > /dev/null; echo "failed with $?"' 'sleep 1; sed -i "s/return 2/return 1/" src/drv.c' '$C test:all | grep -E "TESTED|FAILED:|PASSED:"' '$C summary'
project stale_gcov; base
seq_ "gcov reports, after test_b ran by name and the source then moved" '$C gcov:test_b > /dev/null; echo "$?"' 'sleep 1; printf "#include \"drv.h\"\n\nint unused(void){ return 7; }\n\nint drv(void){ return 1; }\n" > src/drv.c' '$C gcov:all' 'cat build/artifacts/gcov/gcovr/GcovCoverage.txt'
project gcov; base; mkdir -p x; seq_ "gcov:all" '$C gcov:all' 'cat build/artifacts/gcov/gcovr/GcovCoverage.txt; ls build/artifacts/gcov/gcovr'
project cpp; base; printf 'int uart(void){ int a[2]; a[2]=1; return a[0]; }\n' > common/uart.c; seq_ "cppcheck" '$C cppcheck:all' '$C cppcheck:src/b/uart.c'
project module; base; seq_ "module tasks" '$C module:create[zed]' '$C files:source' '$C module:destroy[zed]' '$C module:create[uart]' '$C module:destroy[a/uart]' 'find src test | sort'
