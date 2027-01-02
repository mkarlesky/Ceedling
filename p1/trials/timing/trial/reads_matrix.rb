# Step 2: every task, with each plugin alone and all together, under trial/record_reads.rb.
#   BASE=<checkout> OUT=<directory> ruby trial/reads_matrix.rb
# Prints one line for each distinct read before the collection point would come, and the sites.
require_relative 'project'

OUT = ENV.fetch( 'OUT' )
CED = ENV.fetch( 'CED', Trial::BASE )
FileUtils.rm_rf( OUT )
FileUtils.mkdir_p( OUT )

FILES = Trial.mod( 'a' ).merge( Trial.mod( 'b' ) ).merge( Trial.main( 'a', 'b' ) ).merge(
  'test/test_c.c'          => "#include \"unity.h\"\n#include \"mock_b.h\"\nvoid setUp(void) {}\nvoid tearDown(void) {}\nvoid test_c(void) { TEST_PASS(); }\n",
  'support/help.c'         => "int help(void) { return 0; }\n",
  'sup/supp.xml'           => "<?xml version=\"1.0\"?>\n<suppressions></suppressions>\n",
  'third/dep/src/keep.txt' => 'x'
).freeze

BASE_CONFIG = { project: { release_build: true }, paths: { support: ['support'] } }.freeze

# A dependency already on disk, whose build step writes a header and a source
DEPS = {
  paths: { include: ['src/**'] },
  dependencies: { deps: [{ name: 'Dep', paths: { fetch: 'third/dep', source: 'third/dep/src', build: 'third/dep/src', artifact: 'third/dep/src' },
                           fetch: { method: :none }, build: ["ruby -e \"File.write('dep.h', 'int dep(void);'); File.write('dep.c', 'int dep(void) { return 1; }')\""],
                           artifacts: { includes: ['dep.h'], source: ['./'] } }] }
}.freeze

HOOK = { executable: 'echo', arguments: ['hook'] }.freeze
PLUGINS = {
  'none' => {}, 'gcov' => { gcov: { reports: ['HtmlBasic'] } }, 'cppcheck' => { cppcheck: { reports: ['text'] }, paths: { cppcheck: ['sup'] } }, 'sanitize' => {}, 'valgrind' => {},
  'fff' => {}, 'dependencies' => DEPS, 'beep' => {}, 'command_hooks' => { command_hooks: { pre_build: HOOK, pre_test_build: HOOK, pre_release_build: HOOK, post_build: HOOK } },
  'compile_commands_json_db' => {}, 'module_generator' => {}, 'report_build_warnings_log' => {}, 'report_tests_gtestlike_stdout' => {}, 'report_tests_ide_stdout' => {},
  'report_tests_log_factory' => { report_tests_log_factory: { reports: %w[json junit cppunit html] } }, 'report_tests_pretty_stdout' => {}, 'report_tests_raw_output_log' => {}, 'report_tests_teamcity_stdout' => {}
}.freeze

COMMON = [
  %w[test:all], %w[test:a], ['test:pattern[a]'], ['test:path[test]'], %w[release], %w[release:compile:a.c], %w[test:all release], %w[gen:mocks:all], %w[gen:test_runner:a],
  %w[files:test files:source files:header files:support files:assembly], %w[paths:test paths:source paths:include paths:support], %w[summary], %w[clean], %w[clobber],
  %w[environment], %w[version], %w[dumpconfig dump.yml], %w[test:all clean]
].freeze

OWN = {
  'gcov' => [%w[gcov:all], %w[gcov:a], ['gcov:pattern[a]'], ['gcov:path[test]'], %w[test:all gcov:all]],
  'cppcheck' => [%w[cppcheck:all], %w[cppcheck:a.c], %w[files:cppcheck], %w[paths:cppcheck]],
  'sanitize' => [%w[sanitize:all], %w[sanitize:a], ['sanitize:pattern[a]']], 'valgrind' => [%w[valgrind:all], %w[valgrind:a]],
  'dependencies' => [%w[dependencies:fetch], %w[dependencies:make], %w[dependencies:clean], %w[dependencies:deploy], %w[files:dependencies]],
  'module_generator' => [%w[module:create[x]], %w[module:stub[a]], %w[module:destroy[x]]]
}.freeze

jobs = PLUGINS.flat_map do |name, config|
  (COMMON + OWN.fetch( name, [] )).map { |tasks| [name, name == 'none' ? [] : [name], config, tasks] }
end
# Two report plugins that both take over the console may run together. FFF and a test's own mock hooks too.
everything = PLUGINS.values.reduce { |a, b| Trial.merge( a, b ) }
jobs += (COMMON + OWN.values.flatten( 1 )).map { |tasks| ['all', PLUGINS.keys - ['none'], everything, tasks] }

results = Trial.each_parallel( jobs ) do |label, enabled, config, tasks|
  name = "#{label}__#{tasks.join( '_' ).gsub( /\W/, '-' )}"
  dir  = File.join( OUT, name )
  Trial.write( dir, FILES, Trial.merge( Trial.merge( BASE_CONFIG, config ), { plugins: { enabled: enabled } } ) )
  env  = { 'RUBYOPT' => "-r#{File.expand_path( 'record_reads.rb', __dir__ )}", 'READS_LOG' => File.join( OUT, "#{name}.reads" ), 'READS_LABEL' => "#{label}\t#{tasks.join( ' ' )}" }
  # On the prototype, name the code that sets each point instead
  env  = env.slice( 'READS_LABEL' ).merge( 'CEEDLING_P1_TRACE' => env['READS_LOG'] ) if ENV['POINTS']
  out, code = Trial.run( CED, dir, *tasks, env: env )
  File.write( File.join( OUT, "#{name}.out" ), out )
  FileUtils.rm_rf( dir )
  [label, tasks, code, out.lines.grep( /EXCEPTION|ERROR/ ).first( 2 ).join( ' ' ).strip]
end

results.each { |label, tasks, code, text| puts "exit #{code}  #{label}: #{tasks.join( ' ' )}  #{text}" unless code.zero? }
File.write( File.join( OUT, 'all.tsv' ), Dir.glob( File.join( OUT, '*.reads' ) ).sort.map { |f| File.read( f ) }.join )
puts "runs #{results.size}, reads #{File.foreach( File.join( OUT, 'all.tsv' ) ).count}"
