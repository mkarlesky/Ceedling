. "$(dirname "$(realpath "$0")")/lib.sh"
T='void setUp(void){} void tearDown(void){}'
# Two builds in one command. The hook of the second makes a link to a source that is listed already
base() { mkdir -p src/board_a src/board_b plugins/mine/lib
printf '#include "cfg.h"\nint get(void){ return V; }\n' > src/board_a/uart.c; echo '#define V 1' > src/board_a/cfg.h; echo '#define V 2' > src/board_b/cfg.h
cat > plugins/mine/lib/mine.rb <<'R'
require 'ceedling/plugins/plugin'
class Mine < Plugin
  def pre_test_build(*)
    @n = @n.to_i + 1
    link = 'src/board_b/uart.c'
    File.symlink( '../board_a/uart.c', link ) if @n == 2 && !File.symlink?( link )
  end
end
R
for d in a b; do v=1; [ $d = b ] && v=2; printf '#include "unity.h"\nTEST_SOURCE_FILE("board_%s/uart.c")\nint get(void);\n%s\nvoid test_g(void){ TEST_ASSERT_EQUAL(%s, get()); }\n' $d "$T" $v > test/test_$d.c; done
sed -i "s#:include: .*#:include: ['inc']#; s#stdout\]#stdout, mine]\n  :load_paths: [plugins]#" project.yml; }
project later_source; base
go "the second build's hook makes the link" test:test_a test:test_b
project later_test; base; rm test/test_b.c
sed -i "s#'src/board_b/uart.c'#'test/test_z.c'#; s#'../board_a/uart.c'#'test_a.c'#" plugins/mine/lib/mine.rb
go "the second build's hook makes a link to a test" test:test_a test:test_z
