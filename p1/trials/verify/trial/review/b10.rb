# PATHS_LIBRARIES edited by a .rake file, and replace_flattened_config with a collection
require_relative 'harness'
require_relative 'common'
AB  = Harness.mod( 'a' ).merge( Harness.mod( 'b' ) )
SA  = { 'src/a.c' => "#include \"a.h\"\n#include <string.h>\nint a(void) { return (int)strlen(\"x\"); }\n" }
K10 = /Running |EXCEPTION|ERROR|WARNING|error:|cannot find/
ed  = ->(dir) { Harness.plugin( '', rake: "PATHS_LIBRARIES << '#{dir}'\n" ) }
Harness.add 'a .rake file adds a library directory that holds string.h', files: AB.merge( SA ).merge( 'sdk/lib/string.h' => "#error \"the SDK's own\"\n" ).merge( ed['sdk/lib'] ), config: Harness::MINE, tasks: [%w[test:a]], keep: K10
late = "PATHS_LIBRARIES << 'out/lib'\n"
Harness.add 'a library directory made while the build runs', files: AB.merge( 'f.c' => "int f(void){return 0;}\n", 'src/main.c' => "int f(void);\nint main(void){return f();}\n" ).merge( Harness.plugin( "def pre_link_execute(h)\n return unless h[:context] == :release\n system( 'mkdir -p out/lib && gcc -c f.c -o f.o && ar rcs out/lib/libf.a f.o' )\nend", rake: late ) ),
  config: Harness.merge( Harness::MINE, project: { release_build: true }, libraries: { release: ['f'] } ), tasks: [%w[release], %w[clobber], %w[release]], keep: K10
Harness.add 'replace_flattened_config leaves out a failing test', files: AB.merge( 'test/test_b.c' => Harness.test( 'b', 'b()', 2 ) ).merge( Harness.plugin( "def setup = @ceedling[:configurator].replace_flattened_config( collection_all_tests: COLLECTION_ALL_TESTS.reject { |t| t.match?( /test_b/ ) } )" ) ), config: Harness::MINE, keep: K10
Harness.add 'a library directory that is not there', files: AB.merge( MAIN ).merge( ed['/opt/vendor-sdk/lib'] ), config: Harness.merge( Harness::MINE, project: { release_build: true } ), tasks: [%w[test:all release]], keep: K10
