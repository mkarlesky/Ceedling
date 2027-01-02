# Steps 5, 7, 11: cases picked to break the design, one project each.
#   BASE=<checkout> ruby trial/more_cases.rb [name…]
require_relative 'project'

def klass(name, body) = "require 'ceedling/plugins/plugin'\nclass #{name} < Plugin\n#{body}\nend\n"
PLAIN  = Trial.mod( 'a' ).merge( Trial.mod( 'b' ), Trial.main( 'a', 'b' ) ).freeze
MINE   = { plugins: { load_paths: ['plugins'], enabled: ['mine'] }, project: { release_build: true } }.freeze
COPY   = ->(to) { "File.write( 'test/test_#{to}.c', File.read( 'test/test_a.c' ).gsub( 'test_a', 'test_#{to}' ) )" }
def mine(body, rake = nil) = { 'plugins/mine/lib/mine.rb' => klass( 'Mine', body ) }.merge( rake ? { 'plugins/mine/mine.rake' => rake } : {} )
def dep(name, dir, **more) = { name: name, paths: { fetch: dir, source: dir, build: dir, artifact: dir }, fetch: { method: :none }, build: ["ruby -e \"File.write('#{name}.h', 'int #{name}(void);'); File.write('#{name}.c', 'int #{name}(void) { return 1; }')\""], artifacts: { includes: ["#{name}.h"], source: ['./'] } }.merge( more )
def deps(*list, **more) = Trial.merge( { dependencies: { deps: list }, plugins: { enabled: ['dependencies'] }, project: { release_build: true } }, more )
USES_X = { 'test/test_x.c' => Trial::TEST.call( 'x' ), 'third/x/keep' => '' }.freeze
DROP   = "@ceedling[:configurator].redefine_element( :collection_all_tests, COLLECTION_ALL_TESTS.reject { |path| path.match?( /test_b/ ) } )"
RCC    = { release_compiler: { executable: 'gcc', arguments: ['-c', '"${1}"', '-o "${2}"', '-MMD', '-MF "${4}"', { '-I"$"' => 'COLLECTION_PATHS_SOURCE_INCLUDE_VENDOR' }, { '-isystem"$"' => 'COLLECTION_PATHS_RELEASE_TOOLCHAIN_INCLUDE' }] } }.freeze
AGAIN  = "namespace( :mine ) { task( look: [] ) { puts \"SEEN \#{COLLECTION_ALL_TESTS.size} tests\" } }"

# name => [files, configuration, environment of the version after, command lines…]
CASES = {
  'an earlier task reads, then a hook writes a test'      => [PLAIN.merge( mine( "def pre_test_build(_c, _t) = #{COPY.( 'g' )}", AGAIN ) ), MINE, {}, %w[mine:look test:all]],
  'an earlier task reads, then a dependency is built'     => [PLAIN.merge( USES_X, mine( '', AGAIN ) ), deps( dep( 'x', 'third/x' ), plugins: { load_paths: ['plugins'], enabled: %w[dependencies mine] } ), {}, %w[mine:look test:all]],
  'module:create, then test:all, with a dependency'       => [PLAIN.merge( USES_X ), deps( dep( 'x', 'third/x' ), plugins: { enabled: %w[dependencies module_generator] }, defines: { test: ['TEST'] } ), {}, %w[module:create[n] test:all]],
  'module:create, then test:all'                          => [PLAIN, { plugins: { enabled: ['module_generator'] }, defines: { test: ['TEST'] } }, {}, %w[module:create[n] test:all]],
  'summary, then test:all, with a dependency'             => [PLAIN.merge( USES_X ), deps( dep( 'x', 'third/x' ), plugins: { enabled: %w[dependencies report_tests_pretty_stdout] } ), {}, %w[summary test:all]],
  'test:a, then test:g, whose file its own hook writes'   => [PLAIN.merge( mine( "def pre_test_build(_c, _t) = ((@n = @n.to_i + 1) == 2 && #{COPY.( 'g' )})" ) ), MINE, {}, %w[test:a test:all]],
  'test:all gcov:all, a hook writes a test for gcov only' => [PLAIN.merge( mine( "def pre_test_build(context, _t) = (context.to_s == 'gcov' && #{COPY.( 'g' )})" ) ), Trial.merge( MINE, gcov: { reports: [] }, plugins: { load_paths: ['plugins'], enabled: %w[gcov mine] } ), {}, %w[test:all gcov:all]],
  'release, then a hook of the test build writes a source' => [PLAIN.merge( 'test/test_x.c' => Trial::TEST.call( 'x' ), 'src/x.h' => "int x(void);\n" ).merge( mine( "def pre_test_build(_c, _t) = File.write( 'src/x.c', 'int x(void) { return 1; }' )" ) ), MINE, {}, %w[release test:all]],
  "a tool of a release names the include constants"       => [PLAIN.merge( USES_X, 'src/u.c' => "#include \"x.h\"\nint u(void) { return x(); }\n" ), deps( dep( 'x', 'third/x' ), tools: RCC ), {}, %w[release]],
  "the same, constants keep the test family's values"     => [PLAIN.merge( USES_X, 'src/u.c' => "#include \"x.h\"\nint u(void) { return x(); }\n" ), deps( dep( 'x', 'third/x' ), tools: RCC ), { 'CEEDLING_P1_TEST_CONSTANTS' => '1' }, %w[release]],
  "a release hook reads, constants keep the test family's" => [PLAIN.merge( mine( "def pre_release_build(_t) = File.write( 'src/g.c', 'int g(void) { return 1; }' )\ndef post_release_build(_t) = puts( \"SEEN \#{COLLECTION_ALL_SOURCE.to_a}\" )" ) ), MINE, { 'CEEDLING_P1_TEST_CONSTANTS' => '1' }, %w[test:a release]],
  "the same, constants follow the build"                  => [PLAIN.merge( mine( "def pre_release_build(_t) = File.write( 'src/g.c', 'int g(void) { return 1; }' )\ndef post_release_build(_t) = puts( \"SEEN \#{COLLECTION_ALL_SOURCE.to_a}\" )" ) ), MINE, {}, %w[test:a release]],
  'PATHS_LIBRARIES.concat in a .rake file'                => [PLAIN.merge( 'lib/keep' => '', 'src/a.c' => "#include \"a.h\"\nint z(void);\nint a(void) { return z(); }\n", 'z.c' => "int z(void) { return 1; }\n" ).merge( mine( '', "system( 'gcc -c z.c -o lib/z.o && ar rcs lib/libz9.a lib/z.o' )\nPATHS_LIBRARIES.concat( ['lib'] )" ) ), Trial.merge( MINE, libraries: { placement: :end, flag: '-l${1}', path_flag: '-L ${1}', test: ['z9'], release: ['z9'] } ), {}, %w[test:a]],
  'PATHS_LIBRARIES << in pre_build'                       => [PLAIN.merge( 'lib/keep' => '', 'src/a.c' => "#include \"a.h\"\nint z(void);\nint a(void) { return z(); }\n", 'z.c' => "int z(void) { return 1; }\n" ).merge( mine( "def pre_build(_t) = (system( 'gcc -c z.c -o lib/z.o && ar rcs lib/libz9.a lib/z.o' ); PATHS_LIBRARIES << 'lib')" ) ), Trial.merge( MINE, libraries: { placement: :end, flag: '-l${1}', path_flag: '-L ${1}', test: ['z9'], release: ['z9'] } ), {}, %w[test:a]],
  'PATHS_LIBRARIES << in pre_link_execute'                => [PLAIN.merge( 'lib/keep' => '', 'src/a.c' => "#include \"a.h\"\nint z(void);\nint a(void) { return z(); }\n", 'z.c' => "int z(void) { return 1; }\n" ).merge( mine( "def pre_compile_execute(_h) = (File.exist?( 'lib/libz9.a' ) || (system( 'gcc -c z.c -o lib/z.o && ar rcs lib/libz9.a lib/z.o' ); PATHS_LIBRARIES << 'lib'))" ) ), Trial.merge( MINE, libraries: { placement: :end, flag: '-l${1}', path_flag: '-L ${1}', test: ['z9'], release: ['z9'] } ), {}, %w[test:a]],
  'a dependency kept in build/dependencies'               => [PLAIN.merge( 'test/test_x.c' => Trial::TEST.call( 'x' ), 'build/dependencies/x/keep' => '' ), deps( dep( 'x', 'build/dependencies/x' ) ), {}, %w[test:all], %w[release]],
  'a dependency kept in build/third'                      => [PLAIN.merge( 'test/test_x.c' => Trial::TEST.call( 'x' ), 'build/third/x/keep' => '' ), deps( dep( 'x', 'build/third/x' ) ), {}, %w[test:all], %w[release]],
  "a project's -: takes a dependency's include directory" => [PLAIN.merge( USES_X ), deps( dep( 'x', 'third/x' ), paths: { include: ['src/**', '-:third/x'] } ), {}, %w[test:all]],
  'redefine: filter kept as a change, a hook adds a match' => [PLAIN.merge( mine( "def setup = #{DROP}\ndef pre_test_build(_c, _t) = (#{COPY.( 'b2' )}; #{COPY.( 'c' )})" ) ), MINE, {}, %w[test:all], %w[test:all]],
  'redefine: value as it is, a hook adds files'           => [PLAIN.merge( mine( "def setup = #{DROP}\ndef pre_test_build(_c, _t) = (#{COPY.( 'b2' )}; #{COPY.( 'c' )})" ) ), MINE, { 'CEEDLING_P1_AS_IS' => '1' }, %w[test:all], %w[test:all]],
  'redefine: a block at the point, a hook adds files'     => [PLAIN.merge( mine( "def setup\n  configurator = @ceedling[:configurator]\n  return #{DROP} unless configurator.respond_to?( :collectinator )\n  configurator.redefine_element( :collection_all_tests ) { |tests| tests.reject { |path| path.match?( /test_b/ ) } }\nend\ndef pre_test_build(_c, _t) = (#{COPY.( 'b2' )}; #{COPY.( 'c' )})" ) ), MINE, {}, %w[test:all], %w[test:all]],
  'redefine: map kept as a change, a hook adds a source'  => [PLAIN.merge( 'alt/b.c' => "#include \"b.h\"\nint b(void) { return 1; }\n", 'alt/g.c' => "int g(void) { return 1; }\n" ).merge( mine( "def setup = @ceedling[:configurator].redefine_element( :collection_all_source, PathList.new( COLLECTION_ALL_SOURCE.map { |path| path.sub( 'src/b.c', 'alt/b.c' ) } ) )\ndef pre_test_build(_c, _t) = File.write( 'src/n.c', '' )\ndef post_test_build(_c, _t) = puts( \"SEEN \#{COLLECTION_ALL_SOURCE.to_a}\" )" ) ), MINE, {}, %w[test:all]],
  'a test adds a directory, a hook reads the headers'     => [PLAIN.merge( 'more/m.h' => "#define M 1\n", 'test/test_a.c' => "#include \"unity.h\"\nTEST_INCLUDE_PATH(\"more\")\n#include \"a.h\"\n#include \"m.h\"\nvoid setUp(void) {}\nvoid tearDown(void) {}\nvoid test_a(void) { TEST_ASSERT_EQUAL_INT(M, a()); }\n" ).merge( mine( "def post_test_build(_c, _t) = puts( \"SEEN \#{COLLECTION_ALL_HEADERS.to_a}\" )" ) ), MINE, {}, %w[test:a]],
  'a release alone whose post_build reads the tests'      => [PLAIN.merge( mine( "def post_build(_t) = puts( \"SEEN \#{COLLECTION_ALL_TESTS.to_a}\" )" ) ), MINE, {}, %w[release]],
  'a misspelled test name, with a dependency and a hook'  => [PLAIN.merge( USES_X, mine( "def pre_test_build(_c, _t) = puts( 'SEEN the hook' )" ) ), deps( dep( 'x', 'third/x' ), plugins: { load_paths: ['plugins'], enabled: %w[dependencies mine] } ), {}, %w[test:zz]],
  'clean and clobber, with files a dependency made'       => [PLAIN.merge( USES_X ), deps( dep( 'x', 'third/x' ) ), {}, %w[clean], %w[clobber]],
  'redefine source in setup, and a dependency'            => [PLAIN.merge( USES_X, mine( "def setup = @ceedling[:configurator].redefine_element( :collection_all_source, COLLECTION_ALL_SOURCE.reject { |path| path.match?( /main/ ) } )" ) ), deps( dep( 'x', 'third/x' ), plugins: { load_paths: ['plugins'], enabled: %w[dependencies mine] } ), {}, %w[test:all]],
  'the same, value as it is'                              => [PLAIN.merge( USES_X, mine( "def setup = @ceedling[:configurator].redefine_element( :collection_all_source, COLLECTION_ALL_SOURCE.reject { |path| path.match?( /main/ ) } )" ) ), deps( dep( 'x', 'third/x' ), plugins: { load_paths: ['plugins'], enabled: %w[dependencies mine] } ), { 'CEEDLING_P1_AS_IS' => '1' }, %w[test:all]],
  'builds only: an earlier task reads, then a dependency is built' => [PLAIN.merge( USES_X, mine( '', AGAIN ) ), deps( dep( 'x', 'third/x' ), plugins: { load_paths: ['plugins'], enabled: %w[dependencies mine] } ), { 'CEEDLING_P1_BUILDS_ONLY' => '1' }, %w[mine:look test:all]],
  'builds only: module:create, then test:all'             => [PLAIN.merge( USES_X ), deps( dep( 'x', 'third/x' ), plugins: { enabled: %w[dependencies module_generator] }, defines: { test: ['TEST'] } ), { 'CEEDLING_P1_BUILDS_ONLY' => '1' }, %w[module:create[n] test:all]],
  'builds only: summary, then test:all'                   => [PLAIN.merge( USES_X ), deps( dep( 'x', 'third/x' ), plugins: { enabled: %w[dependencies report_tests_pretty_stdout] } ), { 'CEEDLING_P1_BUILDS_ONLY' => '1' }, %w[summary test:all]],
  'builds only: a hook writes a test'                     => [PLAIN.merge( mine( "def pre_test_build(_c, _t) = #{COPY.( 'g' )}", AGAIN ) ), MINE, { 'CEEDLING_P1_BUILDS_ONLY' => '1' }, %w[mine:look test:all]],
  'redefine what a test build compiles, and a dependency' => [PLAIN.merge( USES_X, mine( "def setup = @ceedling[:configurator].redefine_element( :collection_existing_test_build_input, @ceedling[:configurator].collection_existing_test_build_input.reject { |path| path.match?( /main/ ) } )" ) ), deps( dep( 'x', 'third/x' ), plugins: { load_paths: ['plugins'], enabled: %w[dependencies mine] } ), {}, %w[test:all]],
  'the same collection, value as it is'                   => [PLAIN.merge( USES_X, mine( "def setup = @ceedling[:configurator].redefine_element( :collection_existing_test_build_input, @ceedling[:configurator].collection_existing_test_build_input.reject { |path| path.match?( /main/ ) } )" ) ), deps( dep( 'x', 'third/x' ), plugins: { load_paths: ['plugins'], enabled: %w[dependencies mine] } ), { 'CEEDLING_P1_AS_IS' => '1' }, %w[test:all]],
  'a project with its own Rakefile' => [PLAIN.merge( 'Rakefile' => "require 'ceedling'\nCeedling.load_project\n" ), {}, {}, %w[test:a]],
  'many missing entries'                                  => [PLAIN, { paths: { source: ['src/**', 'n1', 'n2', 'n3', 'n4'] } }, {}, %w[test:a]]
}

chosen = ARGV.empty? ? CASES : CASES.select { |name, _| ARGV.any? { |word| name.include?( word ) } }
DULL   = /Loaded project|> Using|> Working|set up completed|operations completed|-----|^\s*$|👟|Parsing|Collecting|Ingesting|Generating|Extracting|Linking|Running|Compiling (test_|unity|cmock|main|a\.c|b\.c|test\/)|Tests \d|^OK|Skipping|POSSIBLE|•|NOTES|OPTIONS|^\s*\d\.|See the docs|Executed|still not present/
done = Trial.each_parallel( chosen.to_a ) do |name, (files, config, env, *runs)|
  [name, config, files, Trial.versions.to_h do |version, ced|
    Dir.mktmpdir do |dir|
      dir = File.realpath( dir )
      Trial.write( dir, files, config )
      [version, runs.map { |tasks| out, code = Trial.run( ced, dir, *tasks, env: version == 'after' ? env : {} ); [tasks.join( ' ' ), code, Trial.stable( out.gsub( dir, '$P' ) ).lines.map( &:rstrip ).reject { |l| l.match?( DULL ) }] }]
    end
  end]
end
done.each do |name, _, _, versions|
  puts "## #{name}#{' (same)' if versions['before'].map { |r| [r[1], r[2].sort] } == versions['after'].map { |r| [r[1], r[2].sort] }}"
  versions.each { |version, runs| runs.each { |tasks, code, out| puts "  #{version}: ceedling #{tasks} -> exit #{code}", out.first( 24 ).map { |l| "    #{l[0, 220]}" } } }
end
