require_relative 'harness'
H = Harness
MAIN = { 'src/main.c' => "int main(void){return 0;}\n" }
LIB  = ->(extra = {}, art = {}) { { plugins: { enabled: ['dependencies'] }, project: { release_build: true },
  dependencies: { deps: [{ name: 'Foo', paths: { fetch: 'third/foo', source: 'third/foo', build: 'third/foo', artifact: 'third/foo' },
    fetch: { method: :none }, artifacts: { static_libraries: ['libfoo.a'], includes: ['include/foo.h'] }.merge( art ) }.merge( extra ) ] } } }
FOO = { 'third/foo/include/foo.h' => "int foo(void);\n", 'third/foo/foo.c' => "#include \"include/foo.h\"\nint foo(void){return 1;}\n" }
MK  = 'cd third/foo && gcc -c foo.c -o foo.o && ar rcs libfoo.a foo.o && rm foo.o'
SHOW = /SEEN|EXCEPTION|ERROR|PASSED:|FAILED:|TESTED:|error:|undefined|multiple|Running |-I"third|test_a.c.*gcc|conflict|Ambig|More than|mock/

a = { 'src/a.h' => "int a(void);\n", 'src/a.c' => "#include \"a.h\"\n#include <string.h>\n#include \"foo.h\"\nint a(void) { return (int)strlen(\"x\") * foo(); }\n", 'test/test_a.c' => H.test( 'a' ) }
# The dependency's library sits beside a header that has a system header's name
H.add 'library directory holds string.h', files: a.merge( MAIN ).merge( FOO ).merge( 'third/foo/string.h' => "#error \"the dependency's own string.h, for its target only\"\n" ),
  config: LIB.call, setup: MK, tasks: [%w[test:all], %w[release]]
# The library directory holds the dependency's own config.h, the project has none on a search path
H.add 'library directory, command line', files: a.merge( MAIN ).merge( FOO ), config: LIB.call, setup: MK, tasks: [%w[test:a --verbosity=5]], keep: /-o build\/tests\/out\/test_a\/a\.o|a\.o"|-L/
# A mocked header that the project and a dependency both have
H.add 'mock of a name both have', files: a.merge( MAIN ).merge( FOO ).merge( 'src/port.h' => "int port(void);\n", 'third/foo/include/port.h' => "int port_of_foo(void);\n",
  'src/p.h' => "int p(void);\n", 'src/p.c' => "#include \"p.h\"\n#include \"port.h\"\nint p(void){return port();}\n",
  'test/test_p.c' => "#include \"unity.h\"\n#include \"p.h\"\n#include \"mock_port.h\"\nvoid setUp(void) {}\nvoid tearDown(void) {}\nvoid test_p(void) { port_ExpectAndReturn(1); TEST_ASSERT_EQUAL_INT(1, p()); }\n" ),
  config: LIB.call( {}, includes: ['include/'] ), setup: MK, tasks: [%w[test:all]], keep: SHOW
# A mocked header that only the dependency's include directory has
H.add 'mock of a header in the include directory', files: a.merge( MAIN ).merge( FOO ).merge( 'third/foo/include/port.h' => "int port(void);\n",
  'src/p.h' => "int p(void);\n", 'src/p.c' => "#include \"p.h\"\n#include \"port.h\"\nint p(void){return port();}\n",
  'test/test_p.c' => "#include \"unity.h\"\n#include \"p.h\"\n#include \"mock_port.h\"\nvoid setUp(void) {}\nvoid tearDown(void) {}\nvoid test_p(void) { port_ExpectAndReturn(1); TEST_ASSERT_EQUAL_INT(1, p()); }\n" ),
  config: LIB.call( {}, includes: ['include/'] ), setup: MK, tasks: [%w[test:all]], keep: SHOW
# A release tool that gives the toolchain's list to -isystem. foo's private header lies beside its sources
H.add 'release tool reads the toolchain list, source directory', files: a.merge( FOO ).merge( 'src/main.c' => "#include \"foo_priv.h\"\nint main(void){return FOO_PRIV;}\n", 'third/foo/src/foo_priv.h' => "#define FOO_PRIV 0\n", 'third/foo/src/bar.c' => "int bar(void){return 1;}\n" ),
  config: H.merge( LIB.call( {}, source: ['src/'] ), tools: { release_compiler: { executable: 'gcc', arguments: ['-I"${5}"', '-D"${6}"', { '-isystem "$"' => 'COLLECTION_PATHS_RELEASE_TOOLCHAIN_INCLUDE' }, '-c "${1}"', '-o "${2}"', '-MMD', '-MF "${4}"'] } } ),
  setup: MK, tasks: [%w[release]]
LISTS = %w[PATHS_INCLUDE PATHS_SOURCE PATHS_LIBRARIES PATHS_SOURCE_AND_INCLUDE PATHS_SOURCE_INCLUDE_VENDOR PATHS_TEST_SUPPORT_SOURCE_INCLUDE PATHS_TEST_SUPPORT_SOURCE_INCLUDE_VENDOR PATHS_RELEASE_TOOLCHAIN_INCLUDE PATHS_TEST_TOOLCHAIN_INCLUDE ALL_HEADERS ALL_SOURCE ALL_TESTS RELEASE_BUILD_INPUT EXISTING_TEST_BUILD_INPUT].freeze
H.add 'every list, with a dependency', files: a.merge( MAIN ).merge( FOO ).merge( 'third/foo/src/bar.c' => "int bar(void){return 1;}\n", 'third/foo/src/bar.h' => "int bar(void);\n", 'third/foo/include/other.h' => "\n" )
  .merge( H.plugin( "def post_build(_t)\n%w[#{LISTS.join( ' ' )}].each { |n| puts \"SEEN \#{n} \#{Object.const_get( 'COLLECTION_' + n ).to_a.join( ' ' )}\" }\nputs \"SEEN PATHS_LIBRARIES raw \#{PATHS_LIBRARIES}\"\nend" ) ),
  config: H.merge( LIB.call( {}, source: ['src/'], includes: ['include/'] ), plugins: { load_paths: ['plugins'], enabled: %w[dependencies mine] } ), setup: MK, tasks: [%w[test:all]], keep: /SEEN|ERROR|EXC/
