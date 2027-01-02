#!/bin/bash
# A project whose own path holds a backslash, before P1
CED=${CED:-$BASE}; T=$(mktemp -d); D="$T/a\\b"; mkdir -p "$D"/{src,test}; cd "$D"
printf 'int a(void);\n' > src/a.h; printf '#include "a.h"\nint a(void){return 1;}\n' > src/a.c; printf 'int main(void){return 0;}\n' > src/main.c
printf '#include "unity.h"\n#include "a.h"\nvoid setUp(void){}\nvoid tearDown(void){}\nvoid test_a(void){TEST_ASSERT_EQUAL_INT(1,a());}\n' > test/test_a.c
cfg() { printf -- ":project:\n  :build_root: build\n  :release_build: true\n  :test_file_prefix: test_\n:paths:\n  :test: [$1]\n  :source: [$2]\n  :include: [$2]\n$3" > project.yml; }
run() { rm -rf build; ruby "$CED/bin/ceedling" "$@" > out.txt 2>&1; echo "ceedling $* => exit $?"; sed -E 's/\x1b\[[0-9;]*m//g' out.txt | grep -E 'EXCEPTION|ERROR|WARNING|PASSED|PASS|TESTED|Linking|no test|error:|• ' | sed 's/^/    /'; }
echo "## globs"; cfg 'test/**' 'src/**'; run test:all; run release; run files:source
echo "## plain directories"; cfg test src; run test:all; run release; run files:source
echo "## files listed by name"; cfg test src ":files:\n  :source: [src/a.c, src/main.c]\n  :test: [test/test_a.c]\n"; run test:all; run release; run files:source
echo "## the same by absolute path"; cfg test src ":files:\n  :source: ['$(pwd | sed 's/\\/\\\\/g')/src/a.c']\n"; run files:source
rm -rf "$T"
