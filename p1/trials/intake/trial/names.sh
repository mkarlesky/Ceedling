#!/bin/bash
# names.sh <ceedling tree> <dir>   Step 9: a header of each odd name, built twice, then changed and built again.
# Prints what each run compiled and linked. Run 2 must do nothing and run 3 must compile mod.c.
export T=$1 D=$2; rm -rf "$D"; mkdir -p "$D"; export BUNDLE_GEMFILE=$T/Gemfile
one() { k=$1; n=$2; cc=$3; p=$D/$k.$cc; mkdir -p $p/{src,test}; cd $p
printf '#define VAL 1\n' > "src/$n.h"; printf 'int mod(void);\n' > src/mod.h
printf '#include "mod.h"\n#include "%s.h"\nint mod(void){return VAL;}\n' "$n" > src/mod.c
printf '#include "unity.h"\n#include "mod.h"\nvoid setUp(void){} void tearDown(void){}\nvoid test_m(void){TEST_ASSERT_TRUE(mod());}\n' > test/test_mod.c
cat > project.yml <<Y
:project:
  :build_root: build
  :use_test_preprocessor: :all
:paths:
  :test: ['test/**']
  :source: ['src/**']
  :include: ['src/**']
Y
r=""; for i in 1 2 3; do [ $i = 3 ] && { sleep 1; printf '#define VAL 2\n' > "src/$n.h"; }
timeout 100 ruby -rbundler/setup $T/bin/ceedling test:all > run$i.log 2>&1; r="$r | exit $? $(grep -cE '^Compiling' run$i.log) compiled $(grep -cE '^Linking' run$i.log) linked"; done
echo "| $k | $cc $r |"; }
export -f one
printf '%s\n' plain=mod_cfg space='a b' hash='a#b' dollar='a$b' backslash='a\b' percent='a%b' tab=$'a\tb' utf8='añb' | while IFS= read -r l; do printf '%s\0%s\0gcc\0' "${l%%=*}" "${l#*=}"; done | xargs -0 -P4 -n3 bash -c 'one "$0" "$1" "$2"' | sort
