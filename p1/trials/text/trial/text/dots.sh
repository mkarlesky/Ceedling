#!/bin/bash
# dots.sh [project...]   Step 1. `lnk` is a link to `real/sub`. Each project names lnk/../<place>, where the file
# lies as the kernel reads it (K), as the text collapses (T), or both (B).
# In T the directory real/<place> exists and is empty. In N it doesn't exist.
. $(dirname $0)/lib.sh
put() { # put <dir> <K|T|B> <place> <file> <text with WHO>
 mkdir -p $1/real/sub; [ $2 = N ] || mkdir -p $1/real/$3; [ -e $1/lnk ] || ln -s real/sub $1/lnk
 [ $2 != T ] && [ $2 != N ] && { echo "${5//WHO/kernel}" > $1/real/$3/$4; }
 [ $2 != K ] && { mkdir -p $1/$3; echo "${5//WHO/text}" > $1/$3/$4; }; return 0; }
# The test prints which file set PICK
told() { tst $1 '#define STR(x) #x
#define XSTR(x) STR(x)' 'XSTR(PICK)'; }
one() { k=$1 v=$2 d=$1.$2; cd $W; args=test:all
 H='#define who() "WHO"' C='const char* who(void){return "WHO";}'
 case $k in
 paths_include) base $d "inc,lnk/../w"; put $d $v w who.h "$H"; tst $d '#include "who.h"' 'who()';;
 paths_glob)    base $d "inc,lnk/../w/**"; put $d $v w who.h "$H"; tst $d '#include "who.h"' 'who()';;
 paths_source)  base $d inc "src,lnk/../w"; put $d $v w who.c "$C"; echo 'const char* who(void);' > $d/inc/who.h; tst $d '#include "who.h"' 'who()';;
 files_source)  base $d inc src ":files:
  :source: ['lnk/../w/who.c']"; put $d $v w who.c "$C"; echo 'const char* who(void);' > $d/inc/who.h; tst $d '#include "who.h"' 'who()';;
 directive_inc) base $d; put $d $v w who.h "$H"; tst $d 'TEST_INCLUDE_PATH("lnk/../w")
#include "who.h"' 'who()';;
 directive_src) base $d inc "src,w,real/w"; mkdir -p $d/w; put $d $v w who.c "$C"; echo 'const char* who(void);' > $d/inc/whoa.h; tst $d 'TEST_SOURCE_FILE("lnk/../w/who.c")
#include "whoa.h"' 'who()';;
 include_text|include_pre) [ $k = include_pre ] && PRE=:all; base $d; put $d $v w who.h "$H"; mv $d/lnk $d/w $d/test/ 2>/dev/null; rm -f $d/test/lnk; ln -s ../real/sub $d/test/lnk; tst $d '#include "lnk/../w/who.h"' 'who()';;
 build_root)    base $d; put $d $v . x x; sed -i 's#build_root: build#build_root: lnk/../build#' $d/project.yml; tst $d '#include "a.h"' 'a()';;
 project|project_env) args="test:all --project=lnk/../p/alt.yml"; [ $k = project_env ] && { args=test:all; export CEEDLING_PROJECT_FILE=lnk/../p/alt.yml; }
   base $d; told $d; put $d $v p alt.yml "$(cat $d/project.yml)
:defines:
  :test: ['PICK=WHO']"; rm $d/project.yml;;
 mixin)    args="test:all --mixin=lnk/../p/m.yml"; base $d; told $d; put $d $v p m.yml ":defines:
  :test: ['PICK=WHO']";;
 parents)  base $d inc "src/**"; mkdir -p $d/other/deep; ln -s ../other/deep $d/src/port; echo 'int a_twin(void){return 1;}' > $d/other/deep/twin.c
   echo 'const char* a(void){return "stray";}' > $d/other/a.c; tst $d '#include "a.h"' 'a()'; args="files:source test:all"; export PATHREF_PARENTS=climb;;
 logfile)  args="test:all --logfile=lnk/../log.txt"; base $d; put $d $v . x x; tst $d '#include "a.h"' 'a()';;
 esac
 both $d $args
 case $k in build_root|logfile) for x in before after; do echo "  $d $x made: $(cd $W/$d.$x; ls -d build real/build log.txt real/log.txt 2>/dev/null | tr '\n' ' ')"; done;; esac; }
export -f put one told
for k in ${@:-paths_include paths_glob paths_source files_source directive_inc directive_src include_text include_pre build_root project project_env mixin logfile}; do for v in ${V:-K T N B}; do echo $k $v; done; done | xargs -P ${JOBS:-3} -L1 bash -c 'one $0 $1' | sort
# What the compilers open
mkdir -p $W/cc; cd $W/cc; put . B w who.h 'char w[] = "WHO";'; echo '#include "lnk/../w/who.h"' > t.c; echo '#include "who.h"' > u.c
for cc in gcc clang; do echo "$cc -I.: $($cc -E -P -I. t.c)   -Ilnk/../w: $($cc -E -P -Ilnk/../w u.c)   marker: $($cc -E -I. t.c | grep -m1 who.h)"; done
