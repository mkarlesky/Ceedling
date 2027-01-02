# Sourced by each script here. BEFORE and AFTER are two Ceedling trees.
BEFORE=${BEFORE:?the unchanged tree}; AFTER=${AFTER:?the prototype tree}; W=${W:?an empty directory}
export BEFORE AFTER W
# base <dir> [include entries] [source entries] [more yaml]   A project that builds
base() { mkdir -p $1/{src,test,inc}; cat > $1/project.yml <<Y
:project:
  :build_root: build
  :use_mocks: FALSE
  :use_test_preprocessor: ${PRE:-:none}
  :use_partials: FALSE
:paths:
  :test: ['test']
  :source: [${3:-src}]
  :include: [${2:-inc}]
${4:-}
Y
printf '#include "a.h"\nconst char* a(void){return "a";}\n' > $1/src/a.c; echo 'const char* a(void);' > $1/inc/a.h; }
# tst <dir> <lines ahead of setUp> <C string expression>   A test that prints the expression
tst() { printf '#include "unity.h"\n%s\nvoid setUp(void){} void tearDown(void){}\nvoid test_a(void){ TEST_MESSAGE(%s); }\n' "$2" "$3" > $1/test/test_a.c; }
cee() { local t=$1; shift; BUNDLE_GEMFILE=$t/Gemfile timeout 100 ruby -rbundler/setup $t/bin/ceedling "$@"; }
# both <dir> <ceedling args...>   Two builds in a copy for each version, then one line: exits, what the test printed, and the first error
both() { local d=$1; shift
 for v in before after; do t=$BEFORE; [ $v = after ] && t=$AFTER
  cp -a $W/$d $W/$d.$v; ( cd $W/$d.$v; for n in 1 2; do cee $t "$@" > $W/$d.$v.$n.log 2>&1 < /dev/null; echo -n "$? " >> $W/$d.$v.exit; done )
  said=$(grep -ohE 'INFO: [A-Za-z_0-9]+|SAID-[a-z]+' $W/$d.$v.1.log | sort -u | tr '\n' ' ')
  echo "$d | $v | $(cat $W/$d.$v.exit) | $said| $(grep -hE 'ERROR|EXCEPTION|WARNING|fatal|holds|undefined|specified' $W/$d.$v.1.log | head -${LINES_OF:-1} | tr '\n' ' ' | sed "s#$W/##g" | cut -c1-${CUT:-210})"
 done; }
export -f base tst cee both
