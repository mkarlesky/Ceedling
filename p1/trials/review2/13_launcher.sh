. "$(dirname "$(realpath "$0")")/lib.sh"
T='void setUp(void){} void tearDown(void){}'
one() { printf '#include "unity.h"\n%s\nvoid test_g(void){ TEST_ASSERT_EQUAL(7, VALUE); }\n' "$T" > test/test_s.c; }
project env_tilde; one
CEEDLING_PROJECT_FILE='~nobody_here/p.yml' go "the project file by the environment" version
SHOW='.' LINES_MAX=6; export CEEDLING_PROJECT_FILE='~root/p.yml'; go "the same, an account that exists" test:all; unset CEEDLING_PROJECT_FILE SHOW
# A project file, a mixin and a directory of a new project whose names hold a backslash
project bslash; one; printf ':defines:\n  :test: [VALUE=7]\n' >> project.yml; mv project.yml 'a\b.yml'; 
go "--project with a backslash in the name" test:all '--project=a\b.yml'
go "--logfile with a backslash in the name" test:all '--project=a\b.yml' '--logfile=x\y.log'
project bslash_new
go "new with a backslash in the name" new 'x\y'; find "$WORK"/run-bslash_new-* -mindepth 2 -name project.yml
# Mixins: a link between two others, and by --mixin
project mixlink; one; mkdir mix
printf ':defines:\n  :test: [VALUE=7]\n' > mix/dev.yml; ln -s dev.yml mix/site.yml; printf ':defines:\n  :test: [VALUE=8]\n' > mix/strict.yml
go "--mixin dev strict ./dev" test:all --mixin=mix/dev.yml --mixin=mix/strict.yml --mixin=./mix/dev.yml
go "--mixin dev strict site(link)" test:all --mixin=mix/dev.yml --mixin=mix/strict.yml --mixin=mix/site.yml
