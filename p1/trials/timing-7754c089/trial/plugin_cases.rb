# Step 5. Small project plugins, hooks and Rakefiles, each run twice on both versions.
#   BASE=<checkout> ruby trial/plugin_cases.rb [name…]
# ALWAYS=1 prints the cases that are the same too. ANY_READ=1 has every early read set the point.
require_relative 'project'

# A plugin's Ruby, its .rake file, and the tasks to run
def plugin(body, rake: nil, tasks: %w[test:all], config: {}, files: {}, gen: false)
  all = Trial.mod( 'a' ).merge( Trial.mod( 'b' ) ).merge( Trial.main( 'a', 'b' ) ).merge( 'extra/x.c' => "int x(void) { return 1; }\n", 'inc2/inc2.h' => "#define INC2 1\n" )
  all['plugins/mine/lib/mine.rb'] = "require 'ceedling/plugins/plugin'\nclass Mine < Plugin\n#{body}\nend\n"
  all['plugins/mine/mine.rake']   = rake unless rake.nil?
  # Writes a test as a build starts, in a plugin of its own that loads first
  all['plugins/writer/lib/writer.rb'] = "require 'ceedling/plugins/plugin'\nclass Writer < Plugin\n  def pre_build(_t) = File.write( 'test/test_gen.c', File.read( 'test/test_a.c' ).gsub( 'test_a', 'test_gen' ) )\nend\n" if gen
  base = { project: { release_build: true }, plugins: { load_paths: ['plugins'], enabled: (gen ? ['writer'] : []) + ['mine'] } }
  return [all.merge( files ), Trial.merge( base, config ), tasks]
end

SHOW   = 'puts "SEEN %s tests=#{COLLECTION_ALL_TESTS.to_a.map { |f| File.basename( f ) }.join( %%q(,) )} source=#{COLLECTION_ALL_SOURCE.to_a.join( %%q(,) )} inc=#{COLLECTION_PATHS_INCLUDE.to_a.join( %%q(,) )}"'
AT_END = "def post_build(_t) = #{SHOW % 'post_build'}"
C      = '@ceedling[:configurator]'
DROP   = "#{C}.redefine_element( :collection_all_tests, COLLECTION_ALL_TESTS.reject { |path| path.match?( /test_b/ ) } )"
HOOKS  = { 'pre_build' => '_t', 'pre_test_build' => '_c, _t', 'pre_test' => '_f', 'pre_compile_execute' => '_h', 'post_test_build' => '_c, _t', 'post_build' => '_t', 'summary' => '' }.freeze

CASES = {
  'read in setup'                          => plugin( "def setup = #{SHOW % 'setup'}\n#{AT_END}", gen: true ),
  'read in .rake at load'                  => plugin( AT_END, rake: SHOW % 'rake', gen: true ),
  'own task, with prepare'                 => plugin( AT_END, rake: "task( mine: [:prepare] ) { #{SHOW % 'task'} }", tasks: %w[mine test:all], gen: true ),
  'own task, without prepare'              => plugin( AT_END, rake: "task( :mine ) { #{SHOW % 'task'} }", tasks: %w[mine], gen: true ),
  'own test task, the constant passed'     => plugin( AT_END, rake: "namespace :mine do\n  task( all: [:prepare] ) { @ceedling[:test_invoker].setup_and_invoke( tests: COLLECTION_ALL_TESTS ) }\nend", tasks: %w[mine:all], gen: true ),
  'own test task, a selection passed'      => plugin( AT_END, rake: "namespace :mine do\n  task( all: [:prepare] ) { @ceedling[:test_invoker].setup_and_invoke( tests: COLLECTION_ALL_TESTS.select { |f| f } ) }\nend", tasks: %w[mine:all], gen: true ),
  'kept in setup, read in a hook'          => plugin( "def setup = @tests = #{C}.collection_all_tests\ndef post_build(_t) = puts( \"SEEN kept \#{@tests.to_a.size} \#{@tests.class}\" )", gen: true ),
  'redefine in setup'                      => plugin( "def setup = #{DROP}\n#{AT_END}", gen: true ),
  'redefine in pre_build'                  => plugin( "def pre_build(_t) = #{DROP}\n#{AT_END}", gen: true ),
  'redefine in .rake at load'              => plugin( AT_END, rake: "@ceedling[:configurator].redefine_element( :collection_all_tests, COLLECTION_ALL_TESTS.reject { |path| path.match?( /test_b/ ) } )", gen: true ),
  'redefine in pre_test_build'             => plugin( "def pre_test_build(_c, _t) = #{DROP}\n#{AT_END}" ),
  'redefine in pre_test'                   => plugin( "def pre_test(_f) = #{DROP}\n#{AT_END}" ),
  'redefine source, renamed by map'        => plugin( "def setup = #{C}.redefine_element( :collection_all_source, PathList.new( COLLECTION_ALL_SOURCE.map { |path| path.sub( 'src/b.c', 'extra/x.c' ) } ) )\n#{AT_END}" ),
  'redefine release input in setup'        => plugin( "def setup = #{C}.redefine_element( :collection_release_build_input, #{C}.collection_release_build_input + ['extra/x.c'] )", tasks: %w[release] ),
  'redefine an unrelated setting'          => plugin( "def setup = #{C}.redefine_element( :project_test_file_prefix, 'test_' )\n#{AT_END}" ),
  '<< source in setup'                     => plugin( "def setup = COLLECTION_ALL_SOURCE << 'extra/x.c'\n#{AT_END}" ),
  'concat source in .rake'                 => plugin( AT_END, rake: "COLLECTION_ALL_SOURCE.concat( ['extra/x.c'] )" ),
  '<< test input by the hash in setup'     => plugin( "def setup = #{C}.project_config_hash[:collection_existing_test_build_input] << 'extra/x.c'", files: { 'extra/x.h' => "int x(void);\n", 'test/test_x.c' => Trial::TEST.call( 'x' ) }, config: { paths: { include: ['src/**', 'extra'] } } ),
  '<< COLLECTION_PATHS_INCLUDE in setup'   => plugin( "def setup = COLLECTION_PATHS_INCLUDE << 'inc2'\n#{AT_END}", files: { 'test/test_i.c' => "#include \"unity.h\"\n#include \"inc2.h\"\nvoid setUp(void) {}\nvoid tearDown(void) {}\nvoid test_i(void) { TEST_ASSERT_EQUAL_INT(1, INC2); }\n" } ),
  'concat.uniq! PATHS_INCLUDE in .rake'    => plugin( AT_END, rake: "COLLECTION_PATHS_INCLUDE.concat( ['inc2'] ).uniq!" ),
  '<< PATHS_INCLUDE in pre_compile'        => plugin( "def pre_compile_execute(_h) = (COLLECTION_PATHS_INCLUDE << 'inc2')" ),
  'PATHS_LIBRARIES.concat in .rake'        => plugin( '', rake: "PATHS_LIBRARIES.concat( ['extra'] )", tasks: %w[test:a --verbosity=5] ),
  'config hash :paths in setup'            => plugin( "def setup = @ceedling[:setupinator].config_hash[:paths][:source] << 'extra'\n#{AT_END}" ),
  'paths in config/mine.yml'               => plugin( AT_END, files: { 'plugins/mine/config/mine.yml' => "---\n:paths:\n  :source:\n    - $PLUGIN_PATH/more\n", 'plugins/mine/more/m.c' => "int m(void) { return 1; }\n" } ),
  'paths in config/defaults_mine.rb'       => plugin( AT_END, files: { 'plugins/mine/config/defaults_mine.rb' => "def get_default_config\n  { paths: { mine: ['extra'] }, files: { mine: [] } }\nend\n" }, rake: "task( :mine ) { puts \"SEEN mine \#{COLLECTION_PATHS_MINE.to_a}\" }", tasks: %w[mine test:all] ),
  'index by to_a'                          => plugin( "def setup = puts( \"SEEN \#{COLLECTION_ALL_SOURCE.to_a.index( 'src/b.c' )}\" )\n#{AT_END}", gen: true ),
  'respond_to, ext, +, -, include?'        => plugin( "def post_build(_t) = puts( \"SEEN \#{COLLECTION_ALL_SOURCE.respond_to?( :to_ary )} \#{COLLECTION_ALL_SOURCE.ext( '.o' ).to_a} \#{(COLLECTION_ALL_SOURCE + ['./src/a.c']).size} \#{(COLLECTION_ALL_SOURCE - ['./src/a.c']).to_a} \#{COLLECTION_ALL_SOURCE.include?( './src/a.c' )} \#{COLLECTION_ALL_SOURCE.map { |p| p.pathmap( '%n' ) }}\" )" ),
  'select existing at load'                => plugin( AT_END, rake: "FOUND = COLLECTION_ALL_SOURCE.select { |path| File.exist?( path ) }\ntask( :mine ) { puts \"SEEN \#{FOUND.class} \#{FOUND.to_a}\" }", tasks: %w[mine] ),
  'hook :objects, from the table'          => plugin( "def pre_link_execute(h) = h[:objects] = h[:objects].reject { |object| object.match?( /nothing/ ) }\n#{AT_END}" ),
  'a file task for each source, at load'   => plugin( '', rake: "COLLECTION_ALL_SOURCE.each { |f| file( \"out/\#{File.basename( f )}\" => f ) { |t| puts \"SEEN \#{t.name}\" } }\ntask( mine: COLLECTION_ALL_SOURCE.map { |f| \"out/\#{File.basename( f )}\" } )", tasks: %w[mine] ),
  'task prerequisites: the constant'       => plugin( '', rake: "task( mine: COLLECTION_ALL_SOURCE ) { |t| puts \"SEEN \#{t.prerequisites}\" }", tasks: %w[mine] ),
  'a thread reads in setup'                => plugin( "def setup = Thread.new { #{SHOW % 'thread'} }.join\n#{AT_END}", gen: true ),
  'defined? and const_defined?'            => plugin( "def setup = puts( \"SEEN \#{defined?( COLLECTION_ALL_TESTS ).inspect} \#{Object.const_defined?( :COLLECTION_ALL_TESTS )}\" )" ),
  'form_ path helpers in pre_build'        => plugin( "def pre_build(_t) = puts( \"SEEN \#{@ceedling[:file_path_utils].form_pass_results_filelist( 'r', COLLECTION_ALL_TESTS ).to_a}\" )\n#{AT_END}", gen: true ),
  'dependency pattern: cfg lists replaced' => plugin( '', rake: "cfg = @ceedling[:configurator].project_config_hash\ncfg[:collection_paths_include].replace( cfg[:collection_paths_include].to_a + ['inc2'] )\n%i[collection_all_source collection_release_build_input].each { |k| cfg[k] << 'extra/x.c' }\ntask( :mine ) { #{SHOW % 'task'} }", tasks: %w[mine release] ),
  'inline Ruby in :defines'                => plugin( AT_END, config: { defines: { test: ['N=#{COLLECTION_ALL_TESTS.size}'] } }, tasks: %w[--ruby-replacement test:a] ),
  'inline Ruby in :flags'                  => plugin( AT_END, config: { flags: { test: { compile: ['-DN=#{1 + 1}'] } } }, tasks: %w[--ruby-replacement test:a] ),
  'inline Ruby in :environment'            => plugin( "def post_build(_t) = puts( \"SEEN \#{ENV['NAMES']}\" )", config: { environment: [{ names: '#{defined?( COLLECTION_ALL_TESTS ).inspect}' }] }, tasks: %w[--ruby-replacement test:a] )
}
HOOKS.each { |hook, args| CASES["read in #{hook}"] = plugin( "def #{hook}(#{args}) = #{SHOW % hook}", gen: true, tasks: hook == 'summary' ? %w[summary] : %w[test:all] ) }

def facts(text)
  keep = text.lines.grep( /SEEN|EXCEPTION|WARNING|ERROR|PASS|FAIL|Tests .*Failures|multiple definition|undefined reference|Compiling x\.c|-Wl,-L|NameError|#<|lib\/mine|\.rake/ )
  return keep.map { |l| l.gsub( /\e\[[\d;]*m/, '' ).gsub( %r{/\S*?(?=plugins/mine|build/|src/)}, '' ).strip[0, 300] }.uniq
end

if $PROGRAM_NAME == __FILE__
  names = ARGV.empty? ? CASES.keys : CASES.keys.select { |name| ARGV.any? { |arg| name.include?( arg ) } }
  env   = ENV['ANY_READ'] ? { 'CEEDLING_P1_ANY_READ' => '1' } : {}
  jobs  = names.product( Trial.versions.to_a )
  found = Trial.each_parallel( jobs ) do |name, (_version, ced)|
    files, config, tasks = CASES.fetch( name )
    Dir.mktmpdir do |dir|
      Trial.write( dir, files, config )
      Array.new( 2 ) { out, code = Trial.run( ced, dir, *tasks, env: env ); ["exit #{code}", *facts( out )] }
    end
  end
  jobs.each_with_index.group_by { |(name, _), _| name }.each do |name, both|
    before, after = both.map { |_, index| found[index] }
    next puts( "= same: #{name}#{ENV['ALWAYS'] ? "\n    #{after.first.join( "\n    " )}" : ''}" ) if before == after

    puts "## #{name}"
    { 'before' => before, 'after' => after }.each { |label, runs| runs.uniq.each_with_index { |run, i| puts "  #{label}, run #{runs.uniq.size == 1 ? 'both' : i + 1}:", run.map { |l| "    #{l}" } } }
  end
end
