#!/bin/bash
# Builds each catalog entry's failing project, all at once, on one checkout.
# usage, in the container: entries_here.sh <checkout> <out dir>. On the Mac: CEEDLING_ROOT=… entries.sh <work dir> <out dir> [case names]
# A case is a function `c_<name>` that runs in a directory of its own. `ceedling` runs the checkout.
set -u
work=$1; out=$2; shift 2; mkdir -p "$work" "$out"; out=$(cd "$out" && pwd)
ceedling() { BUNDLE_GEMFILE="$CEEDLING_ROOT/Gemfile" $LIMIT bundle exec ruby "$CEEDLING_ROOT/bin/ceedling" "$@" 2>&1; echo "exit $?"; }
LIMIT=$(command -v timeout >/dev/null && echo "timeout 100" || true)
say() { echo "--- $*"; }
only() { grep -E "WARNING|ERROR|NOTICE|EXCEPTION|[0-9]+ Tests |exit [0-9]+$|Found no|undefined|multiple|No such|does not|yielded" | grep -vE "cmdline_args|And terminated|^-+$" | sort | uniq -c | cut -c1-260; }
# base <extra yaml>: a passing project, src/a.{c,h} with test/test_a.c
base() {
  mkdir -p src inc test
  printf '#ifndef A_H\n#define A_H\nint a(void);\n#endif\n' > inc/a.h; printf '#include "a.h"\nint a(void){return 1;}\n' > src/a.c
  printf '#include "unity.h"\n#include "a.h"\nvoid setUp(void){}\nvoid tearDown(void){}\nvoid test_a(void){TEST_ASSERT_EQUAL(1,a());}\n' > test/test_a.c
}
yml() { cat > project.yml; }
std() { yml <<Y
:project:
  :build_root: build
  :use_mocks: ${MOCKS:-FALSE}
  :use_test_preprocessor: ${PRE:-:none}
  :release_build: ${REL:-FALSE}
  :test_file_prefix: test_
:paths:
  :test: [${TEST:-test/**}]
  :source: [${SRC:-src/**}]
  :include: [${INC:-inc/**}]
${MORE:-}
Y
}
c_ok() { base; std; ceedling test:all | only; }
c_missing_dir() { base; INC="inc/**, vendor/sdk/inc" std; ceedling test:all | only; }
c_missing_glob_base() { base; INC="inc/**, missing/**" std; ceedling test:all | only; }
c_empty_glob() { base; INC="inc/**, inc/zz*" std; ceedling test:all | only; }
c_missing_file() { base; MORE=$':files:\n  :source: [+:src/extra.c]' std; ceedling test:all | only; }
c_missing_file_glob() { base; MORE=$':files:\n  :source: [+:src/zz*.c]' std; ceedling test:all | only; }
c_missing_test() { base; TEST="tset/**" std; ceedling test:all | only; }
c_dc007() { base; mkdir -p real/sub; ln -s real/sub lnk; printf '#define WHO 2\n' > real/b.h; printf '#define WHO 1\n' > b.h
  printf '#include "../b.h"\nint a(void){return WHO-1;}\n' > real/sub/a.c; rm src/a.c; SRC="lnk" INC="inc, lnk" std
  ceedling test:all | only; say "the compiler opened"; find build -name '*.d' | xargs cat | tr ' \\' '\n\n' | grep 'b\.h' | sort -u; say "the dependency cache names"; grep -rhoE '[A-Za-z/.]*b\.h' build/cache build/test/cache 2>/dev/null | sort | uniq -c | head; 
  say "edit real/b.h, expect a rebuild and a failure"; printf '#define WHO 9\n' > real/b.h; ceedling test:all | only; }
c_dc007_tests() { base; mkdir -p real/sub; ln -s real/sub lnk; printf '#define WHO 2\n' > real/b.h; printf '#define WHO 1\n' > b.h
  printf '#include "../b.h"\nint a(void){return WHO-1;}\n' > real/sub/a.c; rm src/a.c; sed -i.bak 's/"a.h"/"a.h"\n#include "..\/lnk\/..\/b.h"/' test/test_a.c; SRC="lnk" INC="inc, lnk" PRE=:all MOCKS=TRUE std
  ceedling test:all | only; say "the compiler opened"; find build -name '*.d' | xargs cat | tr ' \\' '\n\n' | grep 'b\.h' | sort -u; say "the dependency cache names"; grep -rhoE '[A-Za-z/.]*b\.h' build/cache build/test/cache 2>/dev/null | sort | uniq -c | head; 
  say "edit real/b.h, expect a rebuild and a failure"; printf '#define WHO 9\n' > real/b.h; ceedling test:all | only; }
c_dc007_control() { base; mkdir -p real/sub; ln -s real/sub lnk; printf '#define WHO 2\n' > real/b.h; printf '#define WHO 1\n' > b.h
  printf '#include "../b.h"\nint a(void){return WHO-1;}\n' > real/sub/a.c; rm src/a.c; sed -i.bak 's/"a.h"/"a.h"\n#include "..\/lnk\/..\/b.h"/' test/test_a.c; SRC="lnk" INC="inc, lnk" PRE=:none std
  ceedling test:all | only; say "the compiler opened"; find build -name '*.d' | xargs cat | tr ' \\' '\n\n' | grep 'b\.h' | sort -u; say "the dependency cache names"; grep -rhoE '[A-Za-z/.]*b\.h' build/cache build/test/cache 2>/dev/null | sort | uniq -c | head; 
  say "edit real/b.h, expect a rebuild and a failure"; printf '#define WHO 9\n' > real/b.h; ceedling test:all | only; }
c_dc045() { base; sed -i.bak 's/"a.h"/"A.h"/' test/test_a.c; std; ceedling test:all | only; }
c_dc047() { base; mkdir -p proj/other; mv inc/a.h proj/other/; ln -s other proj/lnk; INC="proj/**" std
  sed -i.bak 's/^void setUp/TEST_INCLUDE_PATH("proj\/lnk")\nvoid setUp/' test/test_a.c; ceedling --verbosity=debug test:all | tee log | only; grep -oE -- '-I"?proj[^ "]*' log | sort | uniq -c; }
c_dc061() { base; mkdir -p dep/src; printf 'int dep(void);\n' > dep/src/dep.h; printf '#include "dep.h"\nint dep(void){return 0;}\n' > dep/src/dep.c
  printf '#include "dep.h"\nint main(void){return dep();}\n' > src/main.c
  REL=TRUE MORE=$':plugins:\n  :enabled: [dependencies]\n:dependencies:\n  :deps:\n    - :name: Dep\n      :paths:\n        :fetch: dep\n        :source: dep\n        :build: dep\n        :artifact: dep\n      :fetch:\n        :method: :none\n      :artifacts:\n        :source: [src]' std; ceedling release | only; }
c_dc061_inc() { base; mkdir -p dep/src; printf 'int dep(void);\n' > dep/src/dep.h; printf '#include "dep.h"\nint dep(void){return 0;}\n' > dep/src/dep.c
  printf '#include "dep.h"\nint main(void){return dep();}\n' > src/main.c
  REL=TRUE MORE=$':plugins:\n  :enabled: [dependencies]\n:dependencies:\n  :deps:\n    - :name: Dep\n      :paths:\n        :fetch: dep\n        :source: dep\n        :build: dep\n        :artifact: dep\n      :fetch:\n        :method: :none\n      :artifacts:\n        :source: [src]\n        :includes: [src]' std; ceedling release | only; }
c_dc062() { base; MORE=$':plugins:\n  :enabled: [dependencies]\n:dependencies:\n  :deps:\n    - :name: Dep\n      :paths:\n        :fetch: dep\n        :source: dep\n        :build: dep\n        :artifact: dep\n      :fetch:\n        :method: :none\n      :build:\n        - "sh ../make.sh"\n      :artifacts:\n        :includes: [include/**]' std; printf 'echo ran >> ../ran.txt; mkdir -p include/deep; echo "typedef int x;" > include/deep/x.h; echo "typedef int y;" > include/y.h\n' > make.sh; mkdir dep
  for n in 1 2; do say build $n; ceedling --verbosity=debug test:all | tee log | only; grep -oE -- '-I"?dep[^ "]*' log | sort | uniq -c; done; say files:header; ceedling files:header | grep dep; say "build step ran"; cat ran.txt; }
hook() { printf ':plugins:\n  :enabled: [command_hooks]\n:command_hooks:\n  :%s:\n    :executable: sh\n    :arguments: [gen.sh]\n' "$1"; }
c_dc095_pre_build() { base; mkdir -p src; printf '#!/bin/sh\nprintf "int g(void){return 1;}\\n" > src/g.c; printf "int g(void);\\n" > inc/g.h\n' > gen.sh
  sed -i.bak 's/"a.h"/"a.h"\n#include "g.h"/; s/a()/g()*a()/' test/test_a.c; MORE=$(hook pre_build) std; for n in 1 2; do say build $n; ceedling test:all | only; done; }
c_dc095_pre_release() { base; printf 'printf "int g(void){return 0;}\\n" > src/g.c\n' > gen.sh; printf 'int g(void);\nint main(void){return g();}\n' > src/main.c; REL=TRUE MORE=$(hook pre_release_build) std; for n in 1 2; do say build $n; ceedling release | only; done; }
c_dc095_single() { base; printf 'cp test/test_a.c test/test_gen.c\n' > gen.sh; MORE=$(hook pre_test_build) std; for n in 1 2; do say build $n; ceedling test:test_gen | only; done; }
c_dc072() { base; mkdir -p lib/sub; MORE=$'  :libraries: ["./**"]' std; for n in 1 2; do ceedling --verbosity=debug test:all > log; done; rm -rf build/test/out; ceedling --verbosity=debug test:all > log; only < log; say -L; grep -oE -- '-L ?"?[^ "]+' log | sort -u | tr '\n' ' '; echo; say -I; grep -oE -- '-I ?"[^"]+' log | sort -u | tr '\n' ' '; echo; }
c_dc073() { base; mkdir -p keep; MORE=$'  :libraries: [keep, "keep/zz/**"]' std; ceedling --verbosity=debug test:all | tee log | only; grep -oE -- '-L"?[^ "]*' log | sort -u; }
c_dc075() { base; mkdir -p 'inc/a$HOME'; std; INC="inc, 'inc/a\$HOME'" std; ceedling --verbosity=debug test:all | tee log | only; grep -oE -- '-I"?inc[^ "]*' log | sort -u; }
c_dc090() { base; std; mkdir './~root'; cp project.yml './~root/project.yml'; ceedling --project '~root/project.yml' --logfile '~root/x.log' files:test | tail -4; ls './~root'; }
c_dc091() { base; std; printf ':defines:\n  :test: [FROM_TWICE]\n:flags:\n  :test:\n    :compile: [-DTWICE_FLAG]\n' > twice.yml; ln -s . lnk; for m in lnk/twice.yml ./twice.yml TWICE.yml; do say "--mixin twice.yml --mixin $m"; rm -f out.yml; ceedling dumpconfig out.yml --mixin twice.yml --mixin $m | tail -2; grep -cE 'FROM_TWICE|TWICE_FLAG' out.yml; done; }
c_dc092() { base; printf '#define Q 1\n' > 'inc/q\r.h'; sed -i.bak 's/"a.h"/"a.h"\n#include "q\\r.h"/' test/test_a.c; PRE=:tests std; ceedling test:all | only; grep -rhoE 'q.*r\.h' build/test/preprocess 2>/dev/null | sort -u | head; }
c_symlink_tests() { base; mkdir -p test/uart test/spi shared; mv test/test_a.c shared/; ln -s ../../shared/test_a.c test/uart/test_a.c; ln -s ../../shared/test_a.c test/spi/test_a.c; std; ceedling test:all | only; ceedling files:test | grep test_; }
c_symlink_sources() { base; mkdir -p src/x src/y shared; printf 'static int n=0; int NAME(void){return n;}\n' > shared/c.c; ln -s ../../shared/c.c src/x/c.c; ln -s ../../shared/c.c src/y/c.c; printf 'int main(void){return 0;}\n' > src/main.c; REL=TRUE std; ceedling release | only; ceedling files:source | grep 'c\.c'; }
c_minus_unfetched() { base; mkdir -p third/x; MORE=$':files:\n  :source: ["+:third/x/src/*.c", "-:third/x/src/skipped.c"]\n'$':plugins:\n  :enabled: [dependencies]\n:dependencies:\n  :deps:\n    - :name: X\n      :paths:\n        :fetch: third/x\n        :source: third/x\n        :build: third/x\n        :artifact: third/x\n      :fetch:\n        :method: :none\n      :build:\n        - "sh ../../make.sh"\n      :artifacts:\n        :source: [src]' std; printf 'mkdir -p src; echo "int s;" > src/skipped.c; echo "int k;" > src/kept.c\n' > make.sh; for n in 1 2; do say build $n; ceedling test:all | only; done; ceedling files:source | grep third; }
c_minus_only() { base; mkdir -p third/x; MORE=$':files:\n  :source: ["-:third/x/src/skipped.c"]\n'$':plugins:\n  :enabled: [dependencies]\n:dependencies:\n  :deps:\n    - :name: X\n      :paths:\n        :fetch: third/x\n        :source: third/x\n        :build: third/x\n        :artifact: third/x\n      :fetch:\n        :method: :none\n      :build:\n        - "sh ../../make.sh"\n      :artifacts:\n        :source: [src]' std; printf 'mkdir -p src; echo "int s;" > src/skipped.c; echo "int k;" > src/kept.c\n' > make.sh; for n in 1 2; do say build $n; ceedling test:all | only; done; say 'files:source'; ceedling files:source | grep -E 'third|WARN'; say 'compiled'; find build -name '*.o' | grep -E 'kept|skipped'; }
plug() { mkdir -p plugins/mine/lib; printf "require 'ceedling/plugins/plugin'\nclass Mine < Plugin\n%s\nend\n" "$1" > plugins/mine/lib/mine.rb; MORE=$':plugins:\n  :load_paths: [plugins]\n  :enabled: [mine]' std; cp test/test_a.c test/test_skip.c; }
c_redefine_setup() { base; plug "  def setup; @ceedling[:configurator].redefine_element( :collection_all_tests, COLLECTION_ALL_TESTS.reject { |p| p.match?( /skip/ ) } ); end"; ceedling test:all | only; ceedling test:test_skip | only; }
c_redefine_pre_build() { base; plug "  def pre_build(_); @ceedling[:configurator].redefine_element( :collection_all_tests, COLLECTION_ALL_TESTS.reject { |p| p.match?( /skip/ ) } ); end"; ceedling test:all | only; }
c_append_setup() { base; mkdir more; printf 'int m(void){return 1;}\n' > more/m.c; printf 'int m(void);\n' > inc/m.h; sed -i.bak 's/"a.h"/"a.h"\n#include "m.h"/; s/a()/m()*a()/' test/test_a.c; plug "  def setup; COLLECTION_ALL_SOURCE << 'more/m.c'; COLLECTION_EXISTING_TEST_BUILD_INPUT << 'more/m.c'; end"; ceedling test:all | only; }
directive() { base; mkdir -p src/drivers; mv src/a.c src/drivers/uart.c; { cat; sed 1,2d test/test_a.c; } < /dev/stdin > t.c <<T
#include "unity.h"
#include "a.h"
$1
T
  mv t.c test/test_a.c; INC="${INC:-inc/**}" std; grep TEST_ test/test_a.c | head -1; ceedling test:all | only; }
c_tsf_slash() { directive 'TEST_SOURCE_FILE("drivers/uart.c")'; }
c_tsf_double() { directive 'TEST_SOURCE_FILE("drivers\\uart.c")'; }
c_tsf_single() { directive 'TEST_SOURCE_FILE("drivers\uart.c")'; }
c_tip_single() { INC=inc; mkdir -p ext/files; printf 'typedef int z;\n' > ext/files/z.h; directive 'TEST_SOURCE_FILE("drivers/uart.c")
TEST_INCLUDE_PATH("ext\files")
#include "z.h"'; }
c_missing_wrong_root() { base; mkdir -p test2; cp test/test_a.c test2/test_b.c; TEST="test/**, tset2/**" std; ceedling test:all | only; }
c_hook_dir() { base; printf 'mkdir -p gen && echo "typedef int g;" > gen/g.h\n' > gen.sh; sed -i.bak 's/"a.h"/"a.h"\n#include "g.h"/' test/test_a.c; INC="inc/**, gen" MORE=$(hook pre_build) std; ceedling test:all | only; }
c_case_twins() { base; printf 'int a(void);\n#define LOW 1\n' > inc/foo.h; printf '#define UP 1\n' > inc/Foo.h; sed -i.bak 's/"a.h"/"a.h"\n#include "foo.h"\n#include "Foo.h"/; s/a()/a()*UP*LOW/' test/test_a.c; PRE=:tests std; ceedling test:all | only; ceedling files:header | grep -i foo; }
c_default_two() { base; std; cp project.yml ceedling.yml; ceedling files:test | tail -3; }
cases=("$@"); [ ${#cases[@]} -gt 0 ] || cases=($(declare -F | awk '{print $3}' | grep '^c_' | sed 's/^c_//'))
for c in "${cases[@]}"; do
  ( rm -rf "$work/$c"; mkdir -p "$work/$c"; cd "$work/$c"; "c_$c" > "$out/$c.txt" 2>&1 ) &
  while [ "$(jobs -rp | wc -l)" -ge "${JOBS:-10}" ]; do sleep 0.1; done
done; wait
