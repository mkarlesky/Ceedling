. "$(dirname "$(realpath "$0")")/lib.sh"
T='void setUp(void){} void tearDown(void){}'
links() { mkdir -p vendor/port shared/sdk-2.1 shared/port; ln -s ../shared/sdk-2.1 vendor/sdk; }
# A source, named by a directive through `..` after a link. Only the textual reading exists
project dd_source; links
echo 'int port(void){ return 7; }' > vendor/port/port.c
printf '#include "unity.h"\nTEST_SOURCE_FILE("vendor/sdk/../port/port.c")\nint port(void);\n%s\nvoid test_p(void){ TEST_ASSERT_EQUAL(7, port()); }\n' "$T" > test/test_p.c
sed -i "s#:source: .*#:source: ['src/**', 'vendor/port']#" project.yml
go "TEST_SOURCE_FILE, textual reading alone" test:all
# The same where both readings are collected
project dd_source2; links
echo 'int port(void){ return 7; }' > vendor/port/port.c; echo 'int port(void){ return 8; }' > shared/port/port.c
cp "$WORK/dd_source/test/test_p.c" test/
sed -i "s#:source: .*#:source: ['src/**', 'vendor/port', 'shared/port']#" project.yml
go "TEST_SOURCE_FILE, both readings" test:all
# test: task, a header and a mixin load path by the same road
project dd_mixin; links; mkdir -p vendor/mix
printf ':defines:\n  :test: [VALUE=7]\n' > vendor/mix/dev.yml
printf '#include "unity.h"\n%s\nvoid test_p(void){ TEST_ASSERT_EQUAL(7, VALUE); }\n' "$T" > test/test_p.c
go "--mixin" test:all --mixin=vendor/sdk/../mix/dev.yml
sed -i '1i :mixins:\n  :enabled: [dev]\n  :load_paths: [vendor/sdk/../mix]' project.yml
go ":mixins :load_paths" test:all
project dd_new; links
go "ceedling new" new vendor/sdk/../fresh
find "$WORK"/run-dd_new-* -name project.yml
project dd_plugin; links; mkdir -p vendor/plug/mine/lib
printf "require 'ceedling/plugins/plugin'\nclass Mine < Plugin\n def setup; puts 'mine is loaded ERROR-free'; end\nend\n" > vendor/plug/mine/lib/mine.rb
printf '#include "unity.h"\n%s\nvoid test_p(void){ TEST_PASS(); }\n' "$T" > test/test_p.c
sed -i 's#:enabled: .*#:enabled: [report_tests_pretty_stdout, mine]\n  :load_paths: [vendor/sdk/../plug]#' project.yml
go ":plugins :load_paths" test:all
