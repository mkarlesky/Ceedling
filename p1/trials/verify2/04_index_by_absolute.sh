# OLD=<this branch> NEW=<prototype> WORK=<empty directory> bash 04_index_by_absolute.sh
# The checklist says collection_index.rb needs "no change but comments", since it "compares by ListedPath.place already".
# It compares by ListedPath.absolute. This runs the prototype with that file as the checklist has it (NEW) against the prototype as it is (OLD).
PROTO=$NEW; LIT=$WORK/literal; rm -rf "$LIT"; cp -a "$PROTO" "$LIT"; rm -f "$LIT/.git"
sed -i '/@by_place = /s/ListedPath.place/ListedPath.absolute/; /return @by_place\[/s/ListedPath.place/ListedPath.absolute/' "$LIT/lib/ceedling/paths/collection_index.rb"
grep -n 'by_place' "$LIT/lib/ceedling/paths/collection_index.rb"
TREE1=$OLD
. "$(dirname "$(realpath "$0")")/../review2/lib.sh"
# The Gemfile stays this branch's. Three runs: this branch as OLD, and then the prototype and the literal reading
T='void setUp(void){} void tearDown(void){}'
trio() { OLD=$TREE1 NEW=$PROTO go "$1, before | prototype" "${@:2}"; OLD=$PROTO NEW=$LIT go "$1, prototype | literal" "${@:2}"; }
mk() { echo 'int uart(void);' > src/uart.h; echo 'int uart(void){ return 1; }' > src/uart.c; ln -s src lnk; printf '#include "unity.h"\n%s\n%s\nvoid test_g(void){ TEST_ASSERT_EQUAL(1, uart()); }\n' "$1" "$T" > test/test_x.c; }
project dirlink_directive; mk 'int uart(void);
TEST_SOURCE_FILE("lnk/uart.c")'; trio "TEST_SOURCE_FILE through a linked directory" test:all
project dirlink_support; mk '#include "uart.h"'; sed -i "s/:source: .*/:support: ['lnk']\n  :source: ['src']/" project.yml; trio ":support names the link, :source the directory" test:all
project dirlink_files; mk '#include "uart.h"'; sed -i "s/:source: .*/:source: []/" project.yml; printf ":files:\n  :source: ['lnk/uart.c']\n" >> project.yml; trio ":files names a source through the link" test:all
project dirlink_task; mk '#include "uart.h"'; ln -s test tlnk; trio "test:<path> through a linked directory" test:tlnk/test_x.c; trio "release:compile through a linked directory" release:compile:lnk/uart.c
# The list of supports spells the file through the link, and the list of test inputs through the directory
project dirlink_lists; mk '#include "uart.h"'; echo 'int other(void){ return 2; }' > src/other.c; printf ":files:\n  :support: ['lnk/uart.c']\n" >> project.yml; trio ":files :support through the link, :source the directory" test:all
project dirlink_lists2; mk '#include "uart.h"'; sed -i "s/:source: .*/:support: ['src']\n  :source: []/" project.yml; printf ":files:\n  :source: ['lnk/uart.c']\n" >> project.yml; trio ":files :source through the link, :support the directory" test:all
