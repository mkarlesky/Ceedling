# Random projects. FROM=<seed> TO=<seed> ruby gen.rb   runs each on the three checkouts, twice each, and once more on the
# code before P1 after its hooks have written their files and the build directory is gone ("clean2"), which is what P1b's
# first run should equal. SHOW=<seed> prints one project. HARNESS_AUTO is off.
ENV['HARNESS_AUTO'] = '0'
require_relative 'state'
require 'json'
class Gen
  attr_reader :files, :config, :tasks, :tags
  def initialize(seed)
    @r = Random.new( seed ); @files = {}; @tags = []; @config = {}
    sources; tests; paths; revisions; hooks; plugins; links; task_list
  end
  def pick(list) = list[@r.rand( list.length )]
  def maybe(p) = @r.rand < p

  def sources
    @srcs = ['src'] + %w[src/drv src/hal src/drv/x].select { maybe( 0.5 ) }
    @mods = Array.new( 2 + @r.rand( 4 ) ) { |i| "m#{i}" }
    @home = @mods.to_h { |m| [m, pick( @srcs )] }
    @mods.each_with_index do |m, i|
      dep = maybe( 0.35 ) && i.positive? ? "m#{@r.rand( i )}" : nil
      @files["#{@home[m]}/#{m}.h"] = "int #{m}(void);\n"
      @files["#{@home[m]}/#{m}.c"] = "#include \"#{m}.h\"\n#{"#include \"#{dep}.h\"\n" if dep}int #{m}(void) { return #{dep ? "#{dep}()" : i}; }\n"
      (@deps ||= {})[m] = dep
    end
    @srcs &= @home.values + ['src']
    @leaf = @mods.reject { |m| @deps.values.include?( m ) }.last || @mods.last
    @files['src/main.c'] = "int main(void) { return 0; }\n"
    if maybe( 0.15 ) then @tags << 'twin'; @files["#{pick( @srcs - [@home['m0']] + ['src/other'] )}/m0.h"] = "int m0(void);\n" end
    @files['extra/test_z.c'] = "#include \"unity.h\"\nvoid setUp(void) {}\nvoid tearDown(void) {}\nvoid test_z(void) { TEST_ASSERT_EQUAL_INT( 1, 1 ); }\n"
    (@files['extra/e.c'] = "int e(void) { return 9; }\n"; @files['extra/e.h'] = "int e(void);\n")
  end

  def value(m) = @deps[m] ? value( @deps[m] ) : m[1..].to_i

  def tests
    @tdirs = ['test'] + %w[test/unit test/drv].select { maybe( 0.5 ) }
    @tests = @mods.select { maybe( 0.8 ) }.to_h { |m| [m, pick( @tdirs )] }
    @tests['m0'] ||= 'test'
    @tdirs &= @tests.values + ['test']
    @files['test/support.h'] = '' unless @tests.value?( 'test' )
    @tests.each do |m, dir|
      dep  = @deps[m]
      mock = dep && maybe( 0.6 )
      want = (maybe( 0.04 ) ? 77 : (mock ? 5 : value( m )))
      @files["#{dir}/test_#{m}.c"] = "#include \"unity.h\"\n#include \"#{m}.h\"\n#{"#include \"#{mock ? 'mock_' : ''}#{dep}.h\"\n" if dep}void setUp(void) {}\nvoid tearDown(void) {}\nvoid test_#{m}(void) { #{"#{dep}_ExpectAndReturn( 5 ); " if mock}TEST_ASSERT_EQUAL_INT( #{want}, #{m}() ); }\n"
      # A chain below the first dependency, so the link is whole
      up = dep; chain = []
      while !mock && up && (up = @deps[up]) do chain << "#include \"#{up}.h\"\n" end
      @files["#{dir}/test_#{m}.c"].sub!( "void setUp", "#{chain.join}void setUp" )
    end
  end

  def paths
    src = pick( [['src/**'], ['src/**', '-:src/hal'], ['src/**', '-:src/hal/**'], @srcs, ['src/', 'src/*'], ['./src/**'], ['src/**', 'src'], ['src/**', '-:src/drv/*'], ['src', 'src/**/']].reject { |l| l.include?( 'src/**/' ) } )
    src = ['src/**'] if src.any? { |e| e =~ /-:(.*?)(?:\/\*+)?\z/ && !@srcs.include?( $1 ) } && maybe( 0.9 )
    tst = pick( [['test/**'], ['+:test/**'], @tdirs, ['test/**', '-:test/drv'], ['test', 'test/*']] )
    tst = ['test/**'] if tst.include?( '-:test/drv' ) && !@tdirs.include?( 'test/drv' )
    inc = pick( [['src/**'], src.reject { |e| e.start_with?( '-:' ) }, ['src/**', 'extra'], ['extra', 'src/**']] )
    @config = { project: { release_build: true }, paths: { test: tst, source: src, include: inc } }
    if maybe( 0.3 ) then @config[:project].merge!( compile_threads: 8, test_threads: 8 ); @tags << 'threads' end
    if maybe( 0.15 ) then @config[:project][:use_test_preprocessor] = :all; @tags << 'preprocess' end
  end

  def revisions
    return if maybe( 0.5 )
    f = {}
    f[:source] = [pick( ['extra/e.c', 'extra/*.c', '+:extra/e.c', "-:#{@home[@leaf]}/#{@leaf}.c", "-:src/**/#{@leaf}.c", '-:extra/e.c'] )].uniq if maybe( 0.7 )
    f[:test]   = [pick( ["-:test/**/test_#{@leaf}.c", "-:#{@tests['m0']}/test_m0.c"] )] if maybe( 0.4 )
    f[:include] = [pick( ['extra/e.h', '-:src/m1.h'] )] if maybe( 0.3 )
    @config[:files] = f unless f.empty?
  end

  GENTEST = "#include \"unity.h\"\n#include \"g.h\"\nvoid setUp(void) {}\nvoid tearDown(void) {}\nvoid test_g(void) { TEST_ASSERT_EQUAL_INT( 3, g() ); }\n"
  # Each hook leaves the same files whenever it runs
  def hooks
    @hooks = Hash.new { |h, k| h[k] = [] }
    return if maybe( 0.45 )
    @tags << 'hook'
    w  = ->(path, text) { "FileUtils.mkdir_p( #{File.dirname( path ).inspect} ); File.write( #{path.inspect}, #{text.inspect} ) unless File.exist?( #{path.inspect} )" }
    at = pick( %w[pre_build pre_build pre_test_build pre_release_build] )
    case @r.rand( 6 )
    when 0, 1 then @hooks[at] << w.( 'src/g.h', "int g(void);\n" ) << w.( 'src/g.c', "#include \"g.h\"\nint g(void) { return 3; }\n" ) << w.( 'test/test_g.c', GENTEST ); @gen = true
    when 2 then @hooks[at] << w.( 'src/g.c', "int g(void) { return 3; }\n" )
    when 3 then @hooks[at] << w.( 'gen/g.h', "int g(void);\n" ) << w.( 'gen/g.c', "int g(void) { return 3; }\n" ); %i[source include].each { |k| @config[:paths][k] += ['gen'] }; @tags << 'missing'
    when 4 then f = pick( @files.keys.grep( /test_/ ) + ['src/main.c'] ); (@hooks[at] << "FileUtils.rm_f( #{f.inspect} )"; @tags << 'removes')
    when 5 then @hooks['post_test_build'] << w.( 'src/late.c', "int late(void) { return 1; }\n" ); @tags << 'after'
    end
  end

  EDITS = ["COLLECTION_ALL_SOURCE << 'extra/e.c'", "COLLECTION_RELEASE_BUILD_INPUT << 'extra/e.c'", "COLLECTION_PATHS_INCLUDE << 'extra'", "COLLECTION_ALL_TESTS.concat( ['extra/test_z.c'] )", 'COLLECTION_ALL_HEADERS << "extra/e.h"',
           'C.redefine_element( :collection_all_tests, COLLECTION_ALL_TESTS.reject { |t| t =~ /m1/ } )', 'C.redefine_element( :collection_all_tests, COLLECTION_ALL_TESTS.sort.to_a.reverse )', "C.redefine_element( :collection_all_source, COLLECTION_ALL_SOURCE - ['src/main.c'] )",
           "C.redefine_element( :collection_release_build_input, COLLECTION_RELEASE_BUILD_INPUT + ['extra/e.c'] )", 'C.replace_flattened_config( collection_all_tests: COLLECTION_ALL_TESTS.reject { |t| t =~ /m2/ } )', "PATHS_LIBRARIES << 'extra'", "PATHS_LIBRARIES << 'nolib'",
           'C.redefine_element( :collection_paths_include, COLLECTION_PATHS_INCLUDE.to_a.reverse )', 'C.redefine_element( :collection_all_tests, COLLECTION_ALL_TESTS.to_a.map( &:itself ) )'].freeze
  def plugins
    n = pick( [0, 1, 1, 2] )
    @names = %w[mine other].first( n )
    @names.each do |name|
      Array.new( 1 + @r.rand( 2 ) ) do
        hook = pick( %w[setup setup pre_build pre_test_build pre_release_build rake] )
        edit = pick( EDITS )
        edit = pick( EDITS ) if hook == 'rake' && edit.include?( 'C.' )
        (@edits ||= []) << [name, hook, edit]
      end
      @tags << 'edit'
    end
    if @hooks.any? then @names = (['hooky'] + @names) end
    bodies = Hash.new { |h, k| h[k] = Hash.new { |x, y| x[y] = [] } }
    @hooks.each { |hook, lines| bodies['hooky'][hook].concat( lines ) }
    (@edits || []).each { |name, hook, edit| bodies[name][hook] << edit }
    args = { 'setup' => '', 'pre_build' => '_t', 'pre_release_build' => '_t', 'pre_test_build' => '_c, _t', 'post_test_build' => '_c, _t' }
    @names.each do |name|
      body = bodies[name].reject { |h, _| h == 'rake' }.map { |h, l| "def #{h}(#{args[h]})\n#{l.join( "\n" ).gsub( 'C.', '@ceedling[:configurator].' )}\nend" }.join( "\n" )
      @files.merge!( H.plugin( "require 'fileutils'\n#{body}", name: name, rake: bodies[name].key?( 'rake' ) ? bodies[name]['rake'].join( "\n" ).gsub( 'C.', '@ceedling[:configurator].' ) + "\n" : nil ) )
    end
    @config[:plugins] = { load_paths: ['plugins'], enabled: @names } unless @names.empty?
  end

  def links
    return if maybe( 0.85 )
    case @r.rand( 3 )
    when 0 then @files['src/lnk'] = [:link, '../extra']; @tags << 'link-dir'
    when 1 then f = @files.keys.grep( /test_m/ ).first and (@files['test/test_zlink.c'] = [:link, f.sub( 'test/', '' )]; @tags << 'link-file')
    when 2 then @files['lnk'] = [:link, 'src']; @config[:paths][:include] += ['lnk']; @tags << 'link-twice'
    end
  end

  def task_list
    m = maybe( 0.9 ) ? pick( @tests.keys ) : pick( @mods )
    all = ['test:all', 'test:all', 'test:all', "test:#{m}", 'release', 'release', 'test:pattern[m[01]]', "release:compile:#{pick( @mods )}.c", 'files:source', 'files:test', 'paths:include', 'clean', 'summary', 'test:path[test]', "gen:mocks:#{m}", 'module:create[zz]']
    all += ['test:g', 'release:compile:g.c', 'test:all'] if @gen
    all += ['gcov:all', 'gcov:all'] if maybe( 0.3 )
    @tasks = Array.new( 1 + @r.rand( 3 ) ) { pick( all ) }.uniq
    if @tasks.include?( 'gcov:all' ) then (@config[:plugins] ||= { enabled: [] })[:enabled] |= ['gcov']; @tags << 'gcov' end
    (@config[:plugins] ||= { enabled: [] })[:enabled] |= ['module_generator'] if @tasks.include?( 'module:create[zz]' )
    @tags << 'nomatch' if @tasks.include?( 'test:pattern[m[01]]' ) || @tasks.include?( 'test:path[test]' )
  end
  def edits = @edits || []
  def hooks_text = @hooks
end
if __FILE__ == $PROGRAM_NAME
  if ENV['SHOW'] then g = Gen.new( ENV['SHOW'].to_i ); puts g.tags.inspect, g.tasks.inspect, g.config.to_yaml, g.edits.map( &:inspect ), g.hooks_text.inspect, g.files.keys.inspect; exit end
  out = File.open( ENV.fetch( 'OUT' ), 'a' )
  (ENV['SEEDS'] ? ENV['SEEDS'].split( ',' ).map( &:to_i ) : (ENV.fetch( 'FROM' ).to_i..ENV.fetch( 'TO' ).to_i)).each do |seed|
    g = Gen.new( seed )
    r = H::VERSIONS.to_h do |v, ced|
      dir = File.realpath( Dir.mktmpdir( 'rv-' ) )
      H.write( dir, { files: g.files, config: g.config } )
      runs = Array.new( 2 ) { State.run( ced, dir, g.tasks ) }
      if v == 'before' && g.tags.include?( 'hook' ) then FileUtils.rm_rf( File.join( dir, 'build' ) ); runs << State.run( ced, dir, g.tasks ) end
      FileUtils.rm_rf( dir )
      [v, runs]
    end
    row = { seed: seed, tags: g.tags, tasks: g.tasks, codes: r.transform_values { |x| x.map { |s| s[:code] } } }
    row[:first] = r['before'][0][:messages].first( 2 )
    (r.keys - ['before']).each do |v|
      row[v] = [0, 1].map { |i| State.diff( r['before'][i], r[v][i] ) }
      row["#{v} clean2"] = State.diff( r['before'][2], r[v][0] ) if r['before'][2]
    end
    out.puts( JSON.generate( row ) ); out.flush
  end
end
