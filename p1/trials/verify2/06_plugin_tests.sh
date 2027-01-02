# OLD=<this branch> NEW=<prototype> WORK=<empty directory> bash 06_plugin_tests.sh
# Which tests run where a plugin or a hook has a part. test/a/test_a.c and test/b/test_b.c link to one file, and test/c/test_c.c is plain.
. "$(dirname "$(realpath "$0")")/../review2/lib.sh"
SHOW='TESTED:|PASSED:|FAILED:|EXCEPTION|ERROR|leaves out|undefined|Found no|No tests|Building test ex|Running test_|HOOK'; WIDTH=170; QUIET2=1
T='void setUp(void){} void tearDown(void){}'
base() { mkdir -p common test/{a,b,c}; printf '#include "unity.h"\n#include "cfg.h"\n%s\nvoid test_g(void){ TEST_ASSERT_EQUAL(1, V); }\n' "$T" > common/port.c
  ln -s ../../common/port.c test/a/test_a.c; ln -s ../../common/port.c test/b/test_b.c; for d in a b; do echo '#define V 1' > test/$d/cfg.h; done
  printf '#include "unity.h"\n%s\nvoid test_g(void){ TEST_PASS(); }\n' "$T" > test/c/test_c.c
  sed -i 's/\[report_tests_pretty_stdout\]/[report_tests_pretty_stdout, gcov, sanitize]/' project.yml; }
plugin() { mkdir -p plugins/own/{lib,config}; sed -i 's/, gcov, sanitize\]/, gcov, own]\n  :load_paths: [plugins]/' project.yml
  printf "require 'ceedling/plugins/plugin'\nclass Own < Plugin\n%s\nend\n" "$1" > plugins/own/lib/own.rb; rmdir plugins/own/config; [ -n "$2" ] && echo "$2" > plugins/own/own.rake; true; }
E='@ceedling[:configurator].redefine_element( :collection_all_tests, COLLECTION_ALL_TESTS.reject { |t| t.include?( "/a/" ) } )'
for h in setup pre_build 'pre_test_build(_c=nil,_t=nil)'; do n=${h%%(*}; project edit_$n; base; [ "$n" = pre_build ] && h='pre_build(*_x)'; [ "$n" = pre_test_build ] && h='pre_test_build(*_x)'
plugin "def $h; $E; end"; go "a plugin takes out a, in $n" test:all; go "a plugin takes out a, in $n" test:all gcov:all; done
project hook_makes; base; rm test/b/test_b.c; plugin 'def pre_test_build(*_x); File.symlink( "../../common/port.c", "test/b/test_b.c" ) unless File.symlink?( "test/b/test_b.c" ); end'; go "a hook makes the link" test:all; go "a hook makes the link" test:test_b
project hook_moves; base; printf '#include "unity.h"\n%s\nvoid test_g(void){ TEST_PASS(); }\n' "$T" > common/two.c; plugin '@n=0
def pre_test_build(*_x); @n=(@n||0)+1; File.delete( "test/b/test_b.c" ); File.symlink( @n == 1 ? "../../common/two.c" : "../../common/port.c", "test/b/test_b.c" ); end'; go "a hook moves the link between builds" test:all gcov:all
