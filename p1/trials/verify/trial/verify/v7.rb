require_relative 'common'
K7 = /SEEN|EXCEPTION|ERROR|WARNING|error:|Running |PASS|FAIL|^\s*`gcc .*(-o "build\/release\/project|src\/a\.c")/
GEN = "FileUtils.mkdir_p( 'src/gen' ); File.write( 'src/gen/g.c', \"int g(void){return 3;}\\n\" ) unless File.exist?( 'src/gen/g.c' ); File.write( 'src/gen/size.h', \"#define SIZE 1\\n\" ) unless File.exist?( 'src/gen/size.h' )"
V = '--verbosity=5'
# A plugin appends in setup, and a hook makes a file and a directory: the list's order on run 1 and run 2
H.add 'append in setup, and a hook writes a source: release, three runs', files: AB.merge( MAIN, 'extra/e.c' => "int e(void){return 1;}\n" ).merge( H.plugin( "def setup = ( COLLECTION_RELEASE_BUILD_INPUT << 'extra/e.c' )\ndef pre_release_build( _t ) = ( #{GEN} )" ) ), config: REL.merge( H::MINE ), tasks: [['release', V]], runs: 3, keep: K7
SIZES = { 'src/a.c' => "#include \"a.h\"\n#include \"size.h\"\nint a(void){return SIZE;}\n", 'own/size.h' => "#define SIZE 2\n" }
H.add 'a search path appended in setup, and a hook makes another with a header of that name', files: AB.merge( SIZES ).merge( H.plugin( "def setup = ( COLLECTION_PATHS_INCLUDE << 'own' )\ndef pre_test_build(_c, _t) = ( #{GEN} )" ) ), config: H::MINE.merge( paths: { test: ['test'], source: ['src/**'], include: ['src/**'] } ), tasks: [['test:a', V]], runs: 3, keep: K7
H.add 'the same, where the plugin changes the list by a block-free redefine_element', files: AB.merge( SIZES ).merge( H.plugin( "def setup = @ceedling[:configurator].redefine_element( :collection_paths_include, COLLECTION_PATHS_INCLUDE + ['own'] )\ndef pre_test_build(_c, _t) = ( #{GEN} )" ) ), config: H::MINE.merge( paths: { test: ['test'], source: ['src/**'], include: ['src/**'] } ), tasks: [['test:a', V]], runs: 3, keep: K7
