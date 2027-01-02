require_relative 'common'
JUNIT = { plugins: { enabled: %w[report_tests_log_factory report_tests_pretty_stdout] }, report_tests_log_factory: { reports: ['junit'] } }
COUNT = ['sh', 'grep -o "<testcase name=.test_[a-z]*" build/artifacts/test/junit_tests_report.xml || echo no testcase in the report']
H.add 'junit, a later pattern that matches nothing', files: AB, config: JUNIT, keep: /SEEN|Found no|EXCEPTION|Generating artifact/,
  tasks: [%w[test:all], COUNT, %w[test:pattern[nosuch]], COUNT]
H.add 'junit, test:all and a pattern that matches nothing in one command', files: AB, config: JUNIT, keep: /SEEN|Found no|EXCEPTION|Generating artifact/,
  tasks: [%w[test:all test:pattern[nosuch]], COUNT]
H.add 'junit, two paths, the second holds no test', files: AB, config: JUNIT, keep: /SEEN|Found no|EXCEPTION|Generating artifact/,
  tasks: [%w[test:path[test] test:path[hal]], COUNT]

# The post hook's own fault hides the message that says why nothing was built
hook = ->(cmd) { { plugins: { enabled: ['command_hooks'] }, command_hooks: { post_test_build: { executable: cmd.split.first, arguments: cmd.split[1..] } } } }
H.add 'post_test_build tool fails where nothing was built, misspelled name', files: AB, config: hook.( 'cat build/test/results/test/test_a.pass' ), tasks: [%w[test:nosuch], %w[test:a]], keep: SHOW
H.add 'post_test_build tool fails where nothing was built, misspelled entry', files: AB, config: cfg( hook.( 'ls build/test/results/test' ), paths: { include: ['src/**', 'nosuch'] } ), tasks: [%w[test:all]], keep: SHOW
H.add 'post_test_build tool fails where nothing was built, pattern', files: AB, config: hook.( 'ls build/test/results/test' ), tasks: [%w[test:pattern[nosuch]]], keep: SHOW
H.add 'plugin reads what was tested in post_test_build', files: AB.merge( H.plugin( "def post_test_build(_c, _t) = @ceedling[:test_invoker].each_test_with_sources { |t, s| puts \"SEEN \#{t} \#{s.length}\" }" ) ), config: cfg( H::MINE ),
  tasks: [%w[test:nosuch], %w[test:pattern[nosuch]], %w[test:a], %w[test:a test:pattern[nosuch]]], keep: SHOW

# PATHS_LIBRARIES: order, subtraction, removal
LIBS = MAIN.merge( 'src/main.c' => "int which(void);\nint main(void){return which();}\n", 'own/w.c' => "int which(void){return 1;}\n", 'mine/w.c' => "int which(void){return 2;}\n" )
MKL  = 'for d in own mine; do gcc -c $d/w.c -o $d/w.o && ar rcs $d/libw.a $d/w.o && rm $d/w.o; done'
WHICH = ['sh', 'build/artifacts/release/project.out; echo linked library $?']
LCFG = cfg( REL, paths: { test: [], libraries: ['own'] }, libraries: { release: ['w'] } )
H.add 'a library directory put first by unshift', files: LIBS.merge( H.plugin( "def setup = PATHS_LIBRARIES.unshift( 'mine' )" ) ), setup: MKL, config: cfg( LCFG, H::MINE ), tasks: [%w[release], WHICH], keep: SHOW
H.add 'a library directory put first by replace', files: LIBS.merge( H.plugin( "def pre_release_build(_t) = PATHS_LIBRARIES.replace( ['mine'] + PATHS_LIBRARIES )" ) ), setup: MKL, config: cfg( LCFG, H::MINE ), tasks: [%w[release], WHICH], keep: SHOW
H.add 'a library directory taken out by a -: entry a plugin adds', files: LIBS.merge( H.plugin( "def setup = PATHS_LIBRARIES << '-:own' << 'mine'" ) ), setup: MKL, config: cfg( LCFG, H::MINE ), tasks: [%w[release], WHICH], keep: SHOW
H.add 'a library directory added twice', files: LIBS.merge( H.plugin( "def setup = PATHS_LIBRARIES << './mine' << 'mine' << 'own'" ) ), setup: MKL, config: cfg( LCFG, H::MINE ), tasks: [%w[release --verbosity=5], WHICH], keep: /SEEN|^\s*`gcc.*-L/

# Edits after the point that a build uses today
H.add 'post_test_build adds a source for the release after it', files: AB.merge( MAIN, 'extra/x.c' => "int x(void){return 3;}\n", 'src/main.c' => "int x(void);\nint main(void){return x();}\n" ).merge( H.plugin( "def post_test_build(_c, _t) = (COLLECTION_ALL_SOURCE << 'extra/x.c'; COLLECTION_RELEASE_BUILD_INPUT << 'extra/x.c')" ) ),
  config: cfg( REL, H::MINE ), tasks: [%w[test:a release]], keep: SHOW
H.add 'pre_test_build narrows the tests, post_test_build restores them', files: AB.merge( H.plugin( "def pre_test_build(c, _t)\n @all = COLLECTION_ALL_TESTS.to_a.dup\n @ceedling[:configurator].redefine_element( :collection_all_tests, @all.grep( /test_a/ ) ) if c == :gcov\nend\ndef post_test_build(_c, _t) = @ceedling[:configurator].redefine_element( :collection_all_tests, @all )" ) ),
  config: cfg( H::MINE, plugins: { enabled: %w[mine gcov] } ), tasks: [%w[gcov:all test:all]], keep: SHOW
H.add 'pre_link_execute adds an object to the list a link tool names', files: AB.merge( MAIN, 'obj/x.c' => "int x(void){return 3;}\n", 'src/main.c' => "int x(void);\nint main(void){return x();}\n" ).merge( H.plugin( "def pre_link_execute(a) = (COLLECTION_RELEASE_ARTIFACT_EXTRA_LINK_OBJECTS << 'obj/x.o')" ) ),
  setup: 'gcc -c obj/x.c -o obj/x.o', config: cfg( REL, H::MINE, tools: { release_linker: { executable: 'gcc', arguments: ['${1}', { '$' => 'COLLECTION_RELEASE_ARTIFACT_EXTRA_LINK_OBJECTS' }, '-o "${2}"'] } } ), tasks: [%w[release]], keep: SHOW
H.add 'pre_test_compile_register adds a directory to the list a compile tool names', files: AB.merge( 'inc2/inc2.h' => "#define INC2 1\n", 'src/a.c' => "#include \"a.h\"\n#include \"inc2.h\"\nint a(void) { return INC2; }\n" ).merge( H.plugin( "def pre_test_compile_register(_a) = (COLLECTION_PATHS_SUPPORT << 'inc2' unless COLLECTION_PATHS_SUPPORT.include?( 'inc2' ))" ) ),
  config: cfg( H::MINE, tools: { test_compiler: { executable: 'gcc', arguments: ['-I"${5}"', { '-I"$"' => 'COLLECTION_PATHS_SUPPORT' }, '-D"${6}"', '-c "${1}"', '-o "${2}"'] } } ), tasks: [%w[test:a]], keep: SHOW
H.add 'pre_test sets a list that a tool argument reads', files: AB.merge( H.plugin( "def post_test(_t) = (COLLECTION_ALL_TESTS << 'extra/test_z.c')" ) ), config: cfg( H::MINE ), tasks: [%w[test:a]], keep: SHOW

# A build inside a build
H.add 'pre_test_build runs the release', files: AB.merge( MAIN ).merge( H.plugin( "def pre_test_build(_c, _t) = @ceedling[:release_invoker].setup_and_invoke" ) ), config: cfg( REL, H::MINE ), tasks: [%w[test:all], %w[test:all gcov:all]].first( 1 ), runs: 2, keep: SHOW
H.add 'post_test_build runs the release task', files: AB.merge( MAIN ).merge( H.plugin( "def post_test_build(_c, _t) = Rake::Task['release'].invoke" ) ), config: cfg( REL, H::MINE ), tasks: [%w[test:all test:a]], runs: 2, keep: SHOW
H.add 'pre_test_build runs the release task and edits a list after it', files: AB.merge( MAIN ).merge( H.plugin( "def pre_test_build(_c, _t) = (Rake::Task['release'].invoke; COLLECTION_PATHS_INCLUDE << 'inc2')" ) ), config: cfg( REL, H::MINE ), tasks: [%w[test:all]], runs: 2, keep: SHOW
H.add 'pre_link_execute runs the release task', files: AB.merge( MAIN ).merge( H.plugin( "def pre_test_fixture_execute(_a) = Rake::Task['release'].invoke" ) ), config: cfg( REL, H::MINE ), tasks: [%w[test:all]], runs: 2, keep: SHOW

# Direct writes to the configuration's hash
H.add 'a plugin assigns a collection in the hash', files: AB.merge( H.plugin( "def setup = (h = @ceedling[:configurator].project_config_hash; h[:collection_all_tests] = h[:collection_all_tests].to_a.grep( /test_a/ ))" ) ), config: cfg( H::MINE ), tasks: [%w[test:all], %w[test:b]], keep: SHOW
H.add 'a plugin gives the whole hash back', files: AB.merge( H.plugin( "def setup = (c = @ceedling[:configurator]; c.replace_flattened_config( c.project_config_hash.merge( project_mine: 1 ) ))" ) ), config: cfg( H::MINE ), tasks: [%w[test:all]], keep: SHOW
H.add 'a plugin gives the whole hash back in pre_test', files: AB.merge( H.plugin( "def pre_test(_t) = (c = @ceedling[:configurator]; c.replace_flattened_config( c.project_config_hash.merge( project_mine: 1 ) ))" ) ), config: cfg( H::MINE ), tasks: [%w[test:all]], keep: SHOW
