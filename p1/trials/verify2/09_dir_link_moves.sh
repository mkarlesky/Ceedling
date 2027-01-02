# OLD=<this branch> NEW=<prototype> WORK=<empty directory> bash 09_dir_link_moves.sh
# The second build's hook points a directory link elsewhere. The lists hold the same texts, so CollectionIndexes keeps its index, and the index holds places.
. "$(dirname "$(realpath "$0")")/../review2/lib.sh"
QUIET2=1; SHOW='EXCEPTION|undefined|TESTED|PASSED|FAILED:|Running|::uart.c|At line|cannot'
T='void setUp(void){} void tearDown(void){}'
mk() { mkdir -p store/v1 store/v2 port plugins/mine/lib; for v in 1 2; do echo 'int uart(void);' > store/v$v/uart.h; printf '#include "uart.h"\nint uart(void){ return 1; }\n' > store/v$v/uart.c; done; ln -s ../store/v1 port/current
  for n in a b; do printf '#include "unity.h"\n%s\n%s\nvoid test_g(void){ TEST_ASSERT_EQUAL(1, uart()); }\n' "$1" "$T" > test/test_$n.c; done
  sed -i "s#:source: .*#:source: ['$2']#; s#:include: .*#:include: ['inc', '$2']#; s#stdout\]#stdout, mine]\n  :load_paths: [plugins]#" project.yml
  printf "require 'ceedling/plugins/plugin'\nclass Mine < Plugin\n  def pre_test_build(*_x)\n    @n = (@n || 0) + 1\n    File.delete( 'port/current' ); File.symlink( %s, 'port/current' )\n  end\nend\n" "\"../store/v#{@n}\"" > plugins/mine/lib/mine.rb; }
for p in 'port/**' 'port/*' 'port/current'; do n=$(echo "$p" | tr -dc a-z); [ "$p" = 'port/*' ] && n=star
  project "hdr_$n"; mk '#include "uart.h"' "$p"; go "$p, #include \"uart.h\"" test:test_a test:test_b
  project "dir_$n"; mk 'int uart(void);
TEST_SOURCE_FILE("current/uart.c")' "$p"; go "$p, TEST_SOURCE_FILE" test:test_a test:test_b; done
project hdr_files; mk '#include "uart.h"' 'src'; sed -i "s#:include: .*#:include: ['inc', 'port/current']#" project.yml; printf ":files:\n  :source: ['port/current/uart.c']\n" >> project.yml; go ":files, #include \"uart.h\"" test:test_a test:test_b
# The same in the walk that a plugin adds to: a file added through the link keeps its text
project hdr_plugin; mk '#include "uart.h"' 'src'; sed -i "s#:include: .*#:include: ['inc', 'port/current']#" project.yml; sed -i "s#  def pre_test#  def setup; [COLLECTION_ALL_SOURCE, COLLECTION_EXISTING_TEST_BUILD_INPUT].each { |l| l << 'port/current/uart.c' }; end\n  def pre_test#" plugins/mine/lib/mine.rb; go "a plugin's <<, #include \"uart.h\"" test:test_a test:test_b
