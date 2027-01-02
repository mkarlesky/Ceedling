require_relative 'common'
# Two builds of one kind with a file that appears or goes between them, hooks that fail, a build that fails ahead of another
GEN  = "puts 'SEEN hook'; File.write( 'test/test_gen.c', \"#include \\\"unity.h\\\"\\nvoid setUp(void){}\\nvoid tearDown(void){}\\nvoid test_gen(void){TEST_ASSERT_EQUAL_INT(1,1);}\\n\" )"
T8   = { project: { compile_threads: 8, test_threads: 8 } }.freeze
ONLY = /SEEN|EXCEPTION|ERROR|WARNING|error:|Running |Found no|Could not|undefined|FAIL|PASSED|Compiling [a-z]+\.c|Untested| • /
def mine(body, rake: nil) = H.plugin( body, rake: rake )
BAD  = { 'src/b.c' => "#include \"b.h\"\nint b(void) { return nope; }\n" }

H.add 'a test appears between two builds', files: AB.merge( mine( "def post_test_build(_c, _t)\n #{GEN} unless File.exist?( 'test/test_gen.c' )\nend" ) ), config: cfg( H::MINE, T8, plugins: { enabled: %w[mine gcov] } ), tasks: [%w[test:all gcov:all]], runs: 2, keep: ONLY
H.add 'a test goes between two builds', files: AB.merge( mine( "def post_test_build(c, _t) = (File.delete( 'test/test_b.c' ) if File.exist?( 'test/test_b.c' ))" ) ), config: cfg( H::MINE, T8, plugins: { enabled: %w[mine gcov] } ), tasks: [%w[test:all gcov:all]], runs: 2, keep: ONLY
H.add 'a test goes between, then is named', files: AB.merge( mine( "def post_test_build(c, _t) = (File.delete( 'test/test_b.c' ) if File.exist?( 'test/test_b.c' ))" ) ), config: cfg( H::MINE ), tasks: [%w[test:a test:b]], keep: ONLY
H.add 'a source goes before the release', files: AB.merge( MAIN, 'src/gone.c' => "int gone;\n" ).merge( mine( "def pre_release_build(_t) = File.delete( 'src/gone.c' )" ) ), config: cfg( REL, H::MINE ), tasks: [%w[test:all release]], keep: ONLY
H.add 'each build writes its own source, and removes it', files: AB.merge( MAIN ).merge( mine( "def pre_release_build(_t) = File.write( 'src/r.c', 'int r;' )\ndef post_release_build(_t) = File.delete( 'src/r.c' )\ndef pre_test_build(_c, _t) = File.write( 'src/t.c', 'int t;' )\ndef post_test_build(_c, _t) = File.delete( 'src/t.c' )" ) ), config: cfg( REL, H::MINE, T8 ), tasks: [%w[release test:all gcov:all]], runs: 2, keep: ONLY

# Hooks that fail
%w[pre_build pre_test_build post_test_build post_build pre_test].each do |hook|
  args = { 'pre_build' => '_t', 'post_build' => '_t', 'pre_test' => '_t' }.fetch( hook, '_c, _t' )
  log  = (%w[pre_build pre_test_build post_test_build post_build post_error] - [hook]).map { |h| "def #{h}(*) = puts( 'SEEN #{h}' )" }.join( "\n" )
  H.add "#{hook} raises", files: AB.merge( MAIN ).merge( mine( "#{log}\ndef #{hook}(#{args}) = raise( 'from #{hook}' )" ) ), config: cfg( REL, H::MINE ), tasks: [%w[test:a release]], keep: ONLY
end
two = ->(a, b) { mine( "def pre_test_build(_c, _t) = (puts 'SEEN mine pre'; #{a})\ndef post_test_build(_c, _t) = puts( 'SEEN mine post' )" ).merge( H.plugin( "def pre_test_build(_c, _t) = (puts 'SEEN other pre'; #{b})\ndef post_test_build(_c, _t) = puts( 'SEEN other post' )", name: 'other' ) ) }
H.add 'two plugins, the second raises in pre_test_build', files: AB.merge( two.( 'nil', "raise 'no'" ) ), config: cfg( H::MINE, plugins: { enabled: %w[mine other] } ), tasks: [%w[test:a]], keep: ONLY
H.add 'two plugins edit one list in pre_test_build, three builds', files: AB.merge( MAIN, 'i1/x.h' => '', 'i2/y.h' => '' ).merge( two.( "COLLECTION_PATHS_INCLUDE << 'i1'", "COLLECTION_PATHS_INCLUDE << 'i2'; puts \"SEEN \#{COLLECTION_PATHS_INCLUDE.to_a}\"" ) ), config: cfg( H::MINE, REL, plugins: { enabled: %w[mine other gcov] } ), tasks: [%w[test:a test:b gcov:all release]], runs: 2, keep: ONLY

# A build that fails ahead of another
H.add 'a test build fails, then a release', files: AB.merge( MAIN, BAD ), config: cfg( REL, T8 ), tasks: [%w[test:all release]], runs: 2, keep: ONLY
H.add 'a test build fails, then a release, and edits', files: AB.merge( MAIN, BAD ).merge( mine( "def pre_release_build(_t) = (COLLECTION_RELEASE_BUILD_INPUT.replace( %w[src/a.c src/main.c] ))" ) ), config: cfg( REL, H::MINE ), tasks: [%w[test:all release]], runs: 2, keep: ONLY
H.add 'a test fails, then others, graceful', files: AB.merge( MAIN, 'test/test_b.c' => H.test( 'b', 'b()', 5 ) ), config: cfg( REL, T8, plugins: { enabled: %w[gcov report_tests_pretty_stdout] } ), tasks: [%w[test:all gcov:all release --graceful-fail], %w[test:all release]], keep: ONLY
H.add 'misspelled entry, graceful', files: AB, config: { paths: { include: ['src', 'nosuch'] } }, tasks: [%w[test:all --graceful-fail]], keep: /=> exit|EXCEPTION/
H.add 'no tests at all', files: { 'src/a.c' => "int a;\n", 'test/' => '' }.reject { |k, _| k.end_with?( '/' ) }, config: { paths: { test: [] } }, tasks: [%w[test:all], %w[test], %w[test:build_only]], runs: 2, keep: ONLY
H.add 'an empty test directory', files: { 'src/a.c' => "int a;\n" }, setup: 'mkdir -p test', config: REL, tasks: [%w[test:all], %w[test:all test:x]], keep: ONLY

# Edits before, between and after
ED = "def n(h) = puts( \"SEEN \#{h} \#{COLLECTION_ALL_TESTS.to_a} \#{COLLECTION_PATHS_INCLUDE.to_a}\" )\n"
H.add 'edits in every allowed hook', files: AB.merge( MAIN, 'i1/x.h' => '', 'i2/x.h' => '', 'i3/x.h' => '', 'i4/x.h' => '' ).merge( mine( ED + "def setup = (COLLECTION_PATHS_INCLUDE << 'i1'; n( 'setup' ))\ndef pre_build(_t) = (COLLECTION_PATHS_INCLUDE << 'i2'; n( 'pre_build' ))\ndef pre_test_build(_c, _t) = (COLLECTION_PATHS_INCLUDE << 'i3'; n( 'pre_test_build' ))\ndef post_test_build(_c, _t) = n( 'post_test_build' )\ndef pre_release_build(_t) = (COLLECTION_PATHS_INCLUDE << 'i4'; n( 'pre_release_build' ))\ndef post_build(_t) = (COLLECTION_PATHS_INCLUDE << 'i9'; n( 'post_build' ))" ) ),
  config: cfg( REL, H::MINE ), tasks: [%w[test:a release test:b]], keep: ONLY
H.add 'a list changed between builds by tasks', files: AB.merge( MAIN ).merge( mine( '', rake: "task( :less ) { @ceedling[:configurator].redefine_element( :collection_all_tests, COLLECTION_ALL_TESTS.reject { |t| t =~ /test_b/ } ) }\ntask( :back ) { @ceedling[:configurator].redefine_element( :collection_all_tests, COLLECTION_ALL_TESTS + ['test/test_b.c'] ) }\ntask( :say ) { puts \"SEEN \#{COLLECTION_ALL_TESTS.to_a}\" }" ) ),
  config: cfg( H::MINE, plugins: { enabled: %w[mine gcov sanitize] } ), tasks: [%w[say test:all less say gcov:all back say sanitize:all say]], keep: ONLY
H.add 'a saved list put back after a hook wrote a test', files: AB.merge( mine( "def setup = @all = COLLECTION_ALL_TESTS.to_a.dup\ndef pre_test_build(c, _t)\n #{GEN}\n @ceedling[:configurator].redefine_element( :collection_all_tests, @all )\nend" ) ), config: cfg( H::MINE ), tasks: [%w[test:all]], runs: 2, keep: ONLY
H.add 'an edit made while a list was short, then the files come', files: AB.merge( mine( "def setup = @ceedling[:configurator].redefine_element( :collection_all_tests, COLLECTION_ALL_TESTS.select { |t| t =~ /test_a/ } )\ndef pre_test_build(c, _t) = (#{GEN})" ) ), config: cfg( H::MINE ), tasks: [%w[test:all]], runs: 2, keep: ONLY

# TEST_INCLUDE_PATH() headers of one build must not reach the next
H.add 'TEST_INCLUDE_PATH headers, a mock, two builds', files: AB.merge( 'inc9/port.h' => "int port(void);\n", 'src/p.c' => "#include \"port.h\"\nint p(void) { return port(); }\n", 'src/p.h' => "int p(void);\n", 'test/test_p.c' => "#include \"unity.h\"\n#include \"p.h\"\n#include \"mock_port.h\"\nTEST_INCLUDE_PATH(\"inc9\")\nvoid setUp(void){}\nvoid tearDown(void){}\nvoid test_p(void){port_ExpectAndReturn(4);TEST_ASSERT_EQUAL_INT(4,p());}\n" ), config: cfg( T8, plugins: { enabled: ['gcov'] } ), tasks: [%w[test:all gcov:all test:p], %w[test:a test:p]], runs: 2, keep: ONLY
