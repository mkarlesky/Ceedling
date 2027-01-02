. "$(dirname "$(realpath "$0")")/lib.sh"
T='void setUp(void){} void tearDown(void){}'
# gcov over two boards that link to one source
project gcov_boards; mkdir -p src/board_a src/board_b common
printf '#include "cfg.h"\nint get(void){ return V; }\nint unused(int x){ if (x) return 1; return 2; }\n' > common/uart.c
for d in a b; do ln -s ../../common/uart.c src/board_$d/uart.c; done; echo '#define V 1' > src/board_a/cfg.h; echo '#define V 2' > src/board_b/cfg.h
printf '#include "unity.h"\nTEST_SOURCE_FILE("board_b/uart.c")\nint get(void);\n%s\nvoid test_g(void){ TEST_ASSERT_EQUAL(2, get()); }\n' "$T" > test/test_b.c
sed -i "s#:include: .*#:include: ['inc']#; s#stdout\]#stdout, gcov]#" project.yml
printf ':gcov:\n  :utilities: [gcovr]\n  :summaries: TRUE\n  :report_task: FALSE\n  :uncovered: TRUE\n' >> project.yml
SHOW='Lines|lines|uart|%|ERROR|WARN|EXCEP|untested|no coverage' go "gcov of the second name" gcov:all
# A hook that moves a link between two builds of one command
project moved; mkdir -p v1 v2 plugins/mine/lib; ln -s v1 current
echo 'int get(void){ return 1; }' > v1/uart.c; echo 'int get(void){ return 2; }' > v2/uart.c; echo 'int get(void);' > v1/uart.h; cp v1/uart.h v2/
cat > plugins/mine/lib/mine.rb <<'R'
require 'ceedling/plugins/plugin'
require 'fileutils'
class Mine < Plugin
  def pre_test_build(*); FileUtils.rm_f( 'current' ); File.symlink( 'v2', 'current' ); end
end
R
sed -i "s#:source: .*#:source: ['src/**', 'current']#; s#:include: .*#:include: ['inc', 'current']#; s#stdout\]#stdout, mine]\n  :load_paths: [plugins]#" project.yml
printf '#include "unity.h"\n#include "uart.h"\n%s\nvoid test_g(void){ TEST_ASSERT_EQUAL(2, get()); }\n' "$T" > test/test_uart.c
go "a hook moves the link" test:all
# A user's .rake file and a plugin narrow sources for a release by folder
project rel_select; mkdir -p src/board_a src/board_b common plugins/mine/lib
printf '#include "cfg.h"\nint get(void){ return V; }\n' > common/uart.c
for d in a b; do ln -s ../../common/uart.c src/board_$d/uart.c; done; echo '#define V 1' > src/board_a/cfg.h; echo '#define V 2' > src/board_b/cfg.h
echo 'int get(void); int main(void){ return get(); }' > src/main.c
cat > plugins/mine/lib/mine.rb <<'R'
require 'ceedling/plugins/plugin'
class Mine < Plugin
  def setup; @ceedling[:configurator].redefine_element( :collection_release_build_input, COLLECTION_RELEASE_BUILD_INPUT.reject { |f| f.include?( 'board_a' ) } ); end
end
R
sed -i "s#:include: .*#:include: ['inc']#; s#stdout\]#stdout, mine]\n  :load_paths: [plugins]#" project.yml
go "plugin picks a board for the release" release
for t in OLD NEW; do f=$(find "$WORK/run-rel_select-$t/build" -name '*.out' | head -1); [ -n "$f" ] && "$f"; echo "$t image returns $?"; done
