S=$1 R=$2
for both in only-old both; do for via in paths files directive; do for v in p1-plan p1-ask; do
d=$S/climb/$both-$via-$v; rm -rf $d; mkdir -p $d/{vendor/port/inc,shared/sdk-2.1,test,src}; cd $d; ln -s ../shared/sdk-2.1 vendor/sdk
echo '#define P 1' > vendor/port/inc/port.h; [ $both = both ] && { mkdir -p shared/port/inc; echo '#define P 2' > shared/port/inc/port.h; }
inc="['src']"; files=""; dir=""
case $via in paths) inc="['src','vendor/sdk/../port/inc']";; files) files=$':files:\n  :include: ["vendor/sdk/../port/inc/port.h"]\n';; directive) dir='TEST_INCLUDE_PATH("vendor/sdk/../port/inc")';; esac
printf ':project:\n  :build_root: build\n:paths:\n  :test: [test]\n  :source: [src]\n  :include: %s\n%s' "$inc" "$files" > project.yml
printf '#include "unity.h"\n#include "port.h"\n%s\nvoid setUp(void){}\nvoid tearDown(void){}\nvoid test_p(void){ TEST_ASSERT_EQUAL_INT(1,P); }\n' "$dir" > test/test_p.c
BUNDLE_GEMFILE=$R/worktrees/$v/Gemfile bundle exec ruby $R/worktrees/$v/bin/ceedling test:all > log 2>&1; x=$?
echo "$both $via $v exit=$x $(grep -E 'FAIL:|ERROR|EXCEPTION|not found|does not|:PASS|port.h' log | head -2 | cut -c1-170 | tr '\n' ' ')"
done; done; done
