# Every bundled plugin on one project with mocks, a Partial, support code and a release, with 8 threads, twice. HARNESS_AUTO=0
ENV['HARNESS_AUTO'] = '0'
require_relative 'state'
FILES = H.mod( 'a' ).merge( H.mod( 'b' ), 'src/main.c' => "int main(void){return 0;}\n", 'src/p.h' => "int p(void);\n", 'src/p.c' => "#include \"p.h\"\n#include \"b.h\"\nint p(void) { return b(); }\n",
  'test/test_p.c' => "#include \"unity.h\"\n#include \"p.h\"\n#include \"mock_b.h\"\nvoid setUp(void){}\nvoid tearDown(void){}\nvoid test_p(void){b_ExpectAndReturn(4);TEST_ASSERT_EQUAL_INT(4,p());}\n",
  'test/support/help.h' => "int help(void);\n", 'test/support/help.c' => "int help(void){return 1;}\n", 'test/test_u.c' => H.test( 'help', 'help()' ).gsub( 'test_help', 'test_u' ), 'src/unused.c' => "int unused(void){return 1;}\n" )
BASECFG = cfg( { project: { release_build: true, compile_threads: 8, test_threads: 8 } }, paths: { test: ['test/**', '-:test/support'], support: ['test/support'], include: ['src/**'] } )
TASKS = { 'bullseye' => nil, 'gcov' => %w[gcov:all test:a gcov:pattern[nosuch] gcov:b release], 'sanitize' => %w[sanitize:all sanitize:a sanitize:pattern[test_b] sanitize:path[nosuch] test:all], 'valgrind' => %w[valgrind:all valgrind:a],
  'cppcheck' => %w[cppcheck:all cppcheck:a.c], 'fff' => %w[test:all release], 'dependencies' => %w[test:all release test:a] }
DEP = { 'third/foo/include/foo.h' => "int foo(void);\n", 'third/foo/src/foo.c' => "int foo(void){return 1;}\n", 'src/main.c' => "#include \"foo.h\"\nint main(void){return foo();}\n", 'third/foo/src/string.h' => "#error the dependency's own\n", 'src/a.c' => "#include <string.h>\n#include \"a.h\"\nint a(void){return 1;}\n" }
def project(plugin)
  more = { plugins: { enabled: [plugin].compact } }
  more[:command_hooks] = %i[pre_build pre_test_build post_test_build pre_release_build post_release_build post_build].to_h { |h| [h, { executable: 'echo', arguments: ["hook #{h}"] }] } if plugin == 'command_hooks'
  more[:report_tests_log_factory] = { reports: %w[junit cppunit json html] } if plugin == 'report_tests_log_factory'
  more[:gcov] = { reports: %w[HtmlDetailed Cobertura], untested_sources: :compile } if plugin == 'gcov'
  more[:dependencies] = { deps: [{ name: 'Foo', paths: { fetch: 'third/foo', source: 'third/foo', build: 'third/foo', artifact: 'third/foo' }, fetch: { method: :none }, artifacts: { includes: ['include/foo.h'], source: ['src'] } }] } if plugin == 'dependencies'
  files = plugin == 'dependencies' ? FILES.merge( DEP ) : FILES
  files = files.merge( 'test/test_p.c' => files['test/test_p.c'].sub( 'b_ExpectAndReturn(4)', 'b_fake.return_val = 4' ) ) if plugin == 'fff'
  return files, cfg( BASECFG, more )
end
names = Dir.children( File.join( H::VERSIONS['before'], 'plugins' ) ).sort.select { |p| ARGV.empty? || ARGV.include?( p ) } - ['bullseye']
queue = Queue.new
names.each { |n| H::VERSIONS.each { |v, ced| queue << [n, v, ced] } }
queue.close
results = {}
Array.new( 3 ) { Thread.new { while (n, v, ced = queue.pop)
  files, config = project( n )
  dir = File.realpath( Dir.mktmpdir( 'rv-' ) )
  H.write( dir, { files: files, config: config } )
  tasks = TASKS[n] || %w[test:all test:a test:pattern[nosuch] release]
  results[[n, v]] = Array.new( 2 ) { State.run( ced, dir, tasks ) } + [State.run( ced, dir, ['summary'] )]
  FileUtils.rm_rf( dir )
end } }.each( &:join )
names.each do |n|
  base = results[[n, 'before']]
  puts "## #{n}: exits #{base.map { |r| r[:code] }.join( ' ' )}, ran #{base.map { |r| r[:ran].length }.join( ' ' )}, commands #{base.map { |r| r[:commands].length }.join( ' ' )}"
  puts base.first[:messages].first( 3 ).map { |l| "     #{l[0, 200]}" } unless base.first[:code].zero?
  (H::VERSIONS.keys - ['before']).each do |v|
    results[[n, v]].each_with_index { |r, i| (d = State.diff( base[i], r )).empty? ? puts( "  #{v} run #{i + 1}: same" ) : puts( "  #{v} run #{i + 1}: DIFFERS", d.map { |k, x| "      #{k}: #{x.inspect[0, 900]}" } ) }
  end
end
