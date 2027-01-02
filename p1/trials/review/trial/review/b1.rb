require_relative 'harness'
H = Harness
AB = H.mod( 'a' ).merge( H.mod( 'b' ) ).merge( 'src/main.c' => "int main(void){return 0;}\n" )
C  = '@ceedling[:configurator]'

inc2 = { 'inc2/inc2.h' => "#define INC2 1\n", 'src/a.c' => "#include \"a.h\"\n#include \"inc2.h\"\nint a(void) { return INC2; }\n" }
H.add 'pre_test_build appends a search path, two tests named', files: AB.merge( inc2 ).merge( H.plugin( "def pre_test_build(_c, _t) = (COLLECTION_PATHS_INCLUDE << 'inc2')" ) ),
  config: H::MINE, tasks: [%w[test:all], %w[test:a test:b]]
H.add 'pre_test_build redefines tests, test then gcov', files: AB.merge( H.plugin( "def pre_test_build(_c, _t) = #{C}.redefine_element( :collection_all_source, COLLECTION_ALL_SOURCE )" ) ),
  config: H.merge( H::MINE, plugins: { enabled: %w[mine gcov] } ), tasks: [%w[test:all gcov:all]]
H.add 'pre_link adds a library directory', files: AB.merge( H.plugin( "def pre_link_execute(_h) = (PATHS_LIBRARIES << 'extra' unless PATHS_LIBRARIES.include?( 'extra' ))" ) ).merge( 'extra/x.h' => "\n" ),
  config: H::MINE, tasks: [%w[test:a]]
H.add 'pre_release_build adds a library directory, after a test build', files: AB.merge( H.plugin( "def pre_release_build(_t) = (PATHS_LIBRARIES << 'extra')" ) ).merge( 'extra/x.h' => "\n" ),
  config: H.merge( H::MINE, project: { release_build: true } ), tasks: [%w[test:a release]]
H.add 'missing entry', files: AB, config: { paths: { test: ['tset/**'] } }, tasks: [%w[test:all], %w[test:a], %w[files:test]], keep: /./
H.add 'two support files with one basename', files: AB.merge( 'sup/x/s.c' => "int s1(void){return 1;}\n", 'sup/y/s.c' => "int s2(void){return 1;}\n" ), config: { paths: { support: ['sup/**'] } }, tasks: [%w[test:a]]
H.add 'plugin replaces a collection by replace_flattened_config', files: AB.merge( H.plugin( "def setup = #{C}.replace_flattened_config( collection_all_tests: COLLECTION_ALL_TESTS.reject { |t| t.match?( /test_b/ ) } )" ) ), config: H::MINE
H.add 'pre_release_build adds a source, two files named', files: AB.merge( 'extra/c.c' => "int c(void){return 1;}\n" ).merge( H.plugin( "def pre_release_build(_t) = (COLLECTION_ALL_SOURCE << 'extra/c.c' unless COLLECTION_ALL_SOURCE.include?( 'extra/c.c' ))" ) ),
  config: H.merge( H::MINE, project: { release_build: true } ), tasks: [%w[release:compile:a.c release:compile:b.c]]
H.add 'pre_release_build adds a path, two files named', files: AB.merge( inc2 ).merge( H.plugin( "def pre_release_build(_t) = (COLLECTION_PATHS_INCLUDE << 'inc2')" ) ),
  config: H.merge( H::MINE, project: { release_build: true } ), tasks: [%w[release:compile:a.c release:compile:b.c]]
