# OLD=<this branch> NEW=<prototype> WORK=<empty directory> bash 03_tests_run.sh
# Which tests run, by each way to ask. test/a/test_a.c and test/b/test_b.c link to one file, and test/c/test_c.c is plain.
. "$(dirname "$(realpath "$0")")/../review2/lib.sh"
SHOW='TESTED:|PASSED:|FAILED:|EXCEPTION|ERROR|leaves out|undefined|Found no|No tests|Building test ex|Running test_|HOOK'; WIDTH=170; QUIET2=1
T='void setUp(void){} void tearDown(void){}'
base() { mkdir -p common test/{a,b,c}; printf '#include "unity.h"\n#include "cfg.h"\n%s\nvoid test_g(void){ TEST_ASSERT_EQUAL(1, V); }\n' "$T" > common/port.c
  ln -s ../../common/port.c test/a/test_a.c; ln -s ../../common/port.c test/b/test_b.c; for d in a b; do echo '#define V 1' > test/$d/cfg.h; done
  printf '#include "unity.h"\n%s\nvoid test_g(void){ TEST_PASS(); }\n' "$T" > test/c/test_c.c
  sed -i 's/\[report_tests_pretty_stdout\]/[report_tests_pretty_stdout, gcov, sanitize]/' project.yml; }
plugin() { mkdir -p plugins/own/{lib,config}; sed -i 's/, gcov, sanitize\]/, gcov, own]\n  :load_paths: [plugins]/' project.yml
  printf "require 'ceedling/plugins/plugin'\nclass Own < Plugin\n%s\nend\n" "$1" > plugins/own/lib/own.rb; echo '---' > plugins/own/config/own.yml; [ -n "$2" ] && echo "$2" > plugins/own/own.rake; true; }
project ways; base
for c in test:all test:build_only 'test:path[b]' 'test:path[test]' 'test:pattern[test_[ab]]' 'test:pattern[_b]' test:test_b test:b/test_b.c test:test/b/test_b.c gcov:all 'gcov:path[b]' 'gcov:pattern[test_]' gcov:test_b sanitize:all sanitize:test_b \
  'test:test_a test:test_b' 'test:all gcov:all' 'test:test_b test:all' 'test:test_c gcov:test_c' ; do go "way" $c; done
project minus; base; printf ":files:\n  :test: ['-:test/a/test_a.c']\n" >> project.yml; go "minus the first" test:all; go "minus the first" test:test_a
project minus2; base; printf ":files:\n  :test: ['-:test/b/test_b.c']\n" >> project.yml; go "minus the second" test:all
project prefix; base; for d in a b; do mv test/$d/test_$d.c test/$d/chk_$d.c; done; mv test/c/test_c.c test/c/chk_c.c; sed -i 's/:use_mocks: TRUE/:use_mocks: TRUE\n  :test_file_prefix: chk_/' project.yml; go "prefix" test:all; go "prefix" test:chk_b
project partials; base; sed -i 's/:use_mocks: TRUE/:use_mocks: TRUE\n  :use_partials: TRUE/; s/:none/:all/' project.yml; echo 'int io(void);' > src/io.h; printf 'static int hid(void){ return 1; }\nint io(void){ return hid(); }\n' > src/io.c
printf '#include "unity.h"\n#include "cfg.h"\n#include "mock_io.h"\n%s\nvoid test_g(void){ io_ExpectAndReturn(V); TEST_ASSERT_EQUAL(1, io()); }\n' "$T" > common/port.c; go "partials and mocks" test:all; go "partials and mocks" test:test_b
project defines; base; printf '#include "unity.h"\n%s\nvoid test_g(void){ TEST_ASSERT_EQUAL(1, V); }\n' "$T" > common/port.c; printf ":defines:\n  :test:\n    test_a: [V=1]\n    test_b: [V=2]\n" >> project.yml; go "defines by test" test:all
project same_name; base; mv test/b/test_b.c test/b/test_a.c; go "two links of one name" test:all; go "two links of one name" test:test_a; go "two links of one name" test:b/test_a.c
project dirs; base; rm -rf test/a test/b; mkdir real; cp common/port.c real/test_r.c; echo '#define V 1' > real/cfg.h; ln -s ../real test/a; ln -s ../real test/b; sed -i "s#:test: .*#:test: ['test/a', 'test/b', 'test/c']#" project.yml; go "two links to one directory" test:all
project dirs_files; cp -a "$WORK/dirs/." .; sed -i "s#:test: .*#:test: ['test/c']#" project.yml; printf ":files:\n  :test: ['test/a/test_r.c', 'test/b/test_r.c']\n" >> project.yml; go "one file by two linked directories, :files" test:all
project dirs_glob; cp -a "$WORK/dirs/." .; sed -i "s#:test: .*#:test: ['test/c']#" project.yml; printf ":files:\n  :test: ['test/a/*.c', 'test/b/*.c']\n" >> project.yml; go "the same by globs" test:all
