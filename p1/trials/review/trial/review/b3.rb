require_relative 'harness'
require_relative 'common'
# Partials and a header only the dependency's include directory adds
p2 = { project: { use_partials: true, use_test_preprocessor: :all } }
part = { 'src/port.h' => "int port(void);\n", 'src/port.c' => "#include \"port.h\"\nstatic int hid(void){return 1;}\nint port(void){return hid();}\n",
  'test/test_port.c' => "#include \"unity.h\"\n#include \"ceedling.h\"\n#include TEST_PARTIAL_PRIVATE_MODULE(port)\nvoid setUp(void) {}\nvoid tearDown(void) {}\nvoid test_hid(void) { TEST_ASSERT_EQUAL_INT(1, hid()); }\n" }
H.add 'Partial of a module, dependency holds the same header', files: A.merge( MAIN ).merge( FOO ).merge( part ).merge( 'third/foo/include/port.h' => "int port_of_foo(void);\n" ), config: H.merge( LIB.call( {}, includes: ['include/'] ), p2 ), setup: MK, keep: SHOW
H.add 'Partial of a module, no dependency', files: A.merge( MAIN ).merge( FOO ).merge( part ), config: H.merge( LIB.call( {}, includes: ['include/'] ), p2 ), setup: MK, keep: SHOW
H.add 'preprocessing, dependency holds the same header', files: A.merge( MAIN ).merge( FOO ).merge( H.mod( 'port' ) ).merge( 'third/foo/include/port.h' => "int port_of_foo(void);\n", 'third/foo/src/port.c' => "int port_of_foo(void){return 3;}\n" ),
  config: H.merge( LIB.call( {}, includes: ['include/'], source: ['src/'] ), project: { use_test_preprocessor: :all } ), setup: MK, keep: SHOW
# Dependency whose artifact path lies below a project path that the project collects
H.add 'dependency inside src', files: { 'src/a.c' => "#include \"a.h\"\n#include \"foo.h\"\nint a(void){return foo();}\n", 'src/a.h' => "int a(void);\n", 'test/test_a.c' => H.test( 'a' ), 'src/foo/foo.h' => "int foo(void);\n", 'src/foo/foo.c' => "#include \"foo.h\"\nint foo(void){return 1;}\n" }.merge( MAIN ),
  config: H.merge( LIB.call, paths: { source: ['src/**', '-:src/foo'], include: ['src'] }, dependencies: { deps: [{ name: 'Foo', paths: { fetch: 'src/foo', source: 'src/foo', build: 'src/foo', artifact: 'src/foo' }, fetch: { method: :none }, artifacts: { includes: ['foo.h'], source: ['.'] } }] } ), keep: SHOW, tasks: [%w[test:all], %w[release]]
# -:files under :files ↳ :include names a dependency's header
H.add 'two dependencies, one header name', files: A.merge( MAIN ).merge( FOO ).merge( 'third/bar/include/port.h' => "int port_b(void);\n", 'third/foo/include/port.h' => "int port(void);\n",
  'src/p.h' => "int p(void);\n", 'src/p.c' => "#include \"p.h\"\n#include \"port.h\"\nint p(void){return port();}\n",
  'test/test_p.c' => "#include \"unity.h\"\n#include \"p.h\"\n#include \"mock_port.h\"\nvoid setUp(void) {}\nvoid tearDown(void) {}\nvoid test_p(void) { port_ExpectAndReturn(1); TEST_ASSERT_EQUAL_INT(1, p()); }\n" ),
  config: H.merge( LIB.call, dependencies: { deps: LIB.call( {}, includes: ['include/'] )[:dependencies][:deps] + [{ name: 'Bar', paths: { fetch: 'third/bar', source: 'third/bar' }, fetch: { method: :none }, artifacts: { includes: ['include/'] } }] } ), setup: MK, keep: SHOW
# A test that the dependency holds
H.add 'missing include directory of a dependency', files: A.merge( MAIN ).merge( FOO ), config: LIB.call( {}, includes: ['include/foo.h', 'nosuch/'] ), setup: MK, keep: SHOW
# command hooks
HOOK = { plugins: { enabled: ['command_hooks'] }, project: { release_build: true } }
gen = "mkdir -p src; printf 'int gen(void);\\n' > src/gen.h; printf '#include \"gen.h\"\\nint gen(void){return 1;}\\n' > src/gen.c"
H.add 'a hook that cleans and rewrites a directory', files: H.mod( 'a' ).merge( MAIN ).merge( 'gen/old.h' => "\n", 'gen.sh' => "rm -rf gen; mkdir gen; echo '#define G 1' > gen/g.h\n" ),
  config: H.merge( HOOK, paths: { include: ['src/**', 'gen'] }, command_hooks: { pre_test_build: { executable: 'sh', arguments: ['gen.sh'] } } ), runs: 2
H.add 'a hook that leaves an entry empty', files: H.mod( 'a' ).merge( MAIN ).merge( 'gen/old.c' => "\n", 'gen.sh' => "rm -rf gen\n" ),
  config: H.merge( HOOK, paths: { source: ['src/**', 'gen/**'] }, command_hooks: { post_test_build: { executable: 'sh', arguments: ['gen.sh'] } } ), tasks: [%w[test:all release]]
