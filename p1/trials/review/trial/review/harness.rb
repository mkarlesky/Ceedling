# Runs one small project on several Ceedling checkouts and prints what differs.
#
#   BASE=<checkout before P1> PATHS=<P1a prototype> COLL=<P1b prototype> ruby <cases>.rb [name…]
#   KEEP=<directory> keeps each project there. FULL=1 prints whole logs.
require 'fileutils'
require 'open3'
require 'tmpdir'
require 'yaml'
require 'etc'

module Harness # an empty PATHS or COLL leaves that checkout out
  VERSIONS = { 'before' => ENV['BASE'] || File.expand_path( '../..', __dir__ ), 'P1a' => ENV['PATHS'], 'P1b' => ENV['COLL'] }.reject { |_, dir| dir.to_s.empty? }
  CONFIG = {
    project: { build_root: 'build', use_mocks: true, use_test_preprocessor: :none, test_file_prefix: 'test_', use_backtrace: :none },
    plugins: { enabled: [] },
    paths: { test: ['test/**'], source: ['src/**'], include: ['src/**'], support: [], libraries: [] },
    cmock: { mock_prefix: 'mock_' }
  }.freeze
  CASES = {}
  KEEP_LINES = /SEEN|EXCEPTION|WARNING|ERROR|PASSED:|FAILED:|TESTED:|Error|error:|undefined|multiple def|Could not|can't modify|No such|Running /

  def self.test(mod, call = "#{mod}()", want = 1, incs: [])
    return "#include \"unity.h\"\n#include \"#{mod}.h\"\n#{incs.map { |i| "#include \"#{i}\"\n" }.join}void setUp(void) {}\nvoid tearDown(void) {}\nvoid test_#{mod}(void) { TEST_ASSERT_EQUAL_INT(#{want}, #{call}); }\n"
  end

  def self.mod(name, src: 'src', test: 'test')
    return { "#{src}/#{name}.c" => "#include \"#{name}.h\"\nint #{name}(void) { return 1; }\n", "#{src}/#{name}.h" => "int #{name}(void);\n" }
           .merge( test ? { "#{test}/test_#{name}.c" => self.test( name ) } : {} )
  end

  def self.plugin(body, name: 'mine', rake: nil)
    files = { "plugins/#{name}/lib/#{name}.rb" => "require 'ceedling/plugins/plugin'\nclass #{name.capitalize} < Plugin\n#{body}\nend\n" }
    files["plugins/#{name}/#{name}.rake"] = rake if rake
    return files
  end

  MINE = { plugins: { load_paths: ['plugins'], enabled: ['mine'] } }.freeze

  def self.merge(a, b) = a.merge( b ) { |_, x, y| x.is_a?( Hash ) && y.is_a?( Hash ) ? merge( x, y ) : y }

  # files: path => text, or path => [:link, target]. tasks: a list of command lines. shell: runs ahead of each run but the first
  def self.add(name, files:, config: {}, tasks: [%w[test:all]], runs: 1, keep: KEEP_LINES, versions: nil, env: {}, between: nil, raw: nil, setup: nil)
    CASES[name] = { files: files, config: config, tasks: tasks, runs: runs, keep: keep, versions: versions, env: env, between: between, raw: raw, setup: setup }
  end

  def self.write(dir, c)
    c[:files].each do |path, text|
      full = File.join( dir, path )
      FileUtils.mkdir_p( File.dirname( full ) )
      if text.is_a?( Array ) then File.symlink( text[1], full )
      elsif path.end_with?( '/' ) then FileUtils.mkdir_p( full )
      else File.binwrite( full, text )
      end
    end
    File.write( File.join( dir, 'project.yml' ), c[:raw] || merge( CONFIG, c[:config] ).to_yaml.gsub( 'VERSION', File.basename( dir ) ) ) unless c[:raw] == false
  end

  CLEAN = { 'LC_ALL' => 'C.UTF-8', 'RUBYOPT' => nil, 'BUNDLE_GEMFILE' => nil, 'RUBYLIB' => nil }.freeze

  def self.run(ced, dir, args, env)
    out, status = Open3.capture2e( CLEAN.merge( 'WHICH_CEEDLING' => ced ).merge( env ), 'ruby', File.join( ced, 'bin/ceedling' ), *args, chdir: dir )
    return out.force_encoding( 'UTF-8' ).scrub, status.exitstatus
  end

  def self.facts(out, keep, ced)
    lines = out.lines.map { |l| l.gsub( /\e\[[\d;]*m/, '' ).rstrip }
    lines = lines.grep( keep ) unless ENV['FULL']
    return lines.map { |l| l.gsub( ced, '<ced>' ).gsub( %r{/tmp/\S*?/(?:rv|p)-[^/\s'"]+}, '<project>' ).gsub( /\d+(\.\d+)? (milliseconds|seconds|ms)/, 'N' )[0, 420] }.chunk_while { |a, b| a == b }.map( &:first )
  end

  def self.execute(name, label, ced)
    c    = CASES.fetch( name )
    dir  = ENV['KEEP'] ? File.join( ENV['KEEP'], "p-#{name.gsub( /\W+/, '_' )}-#{label}" ) : Dir.mktmpdir( 'rv-' )
    FileUtils.rm_rf( dir ) if ENV['KEEP']
    FileUtils.mkdir_p( dir )
    dir = File.realpath( dir )
    write( dir, c )
    system( c[:setup], chdir: dir ) if c[:setup]
    result = []
    c[:runs].times do |i|
      system( c[:between], chdir: dir ) if i.positive? && c[:between]
      c[:tasks].each do |args|
        out, code = run( ced, dir, args, c[:env] )
        result << ["$ ceedling #{args.join( ' ' )}#{c[:runs] > 1 ? " (run #{i + 1})" : ''}  => exit #{code}", *facts( out, c[:keep], ced ).map { |l| "    #{l}" }]
      end
    end
    return result
  ensure
    FileUtils.rm_rf( dir ) unless ENV['KEEP']
  end

  def self.main(argv)
    names = argv.empty? ? CASES.keys : CASES.keys.select { |n| argv.any? { |a| n.include?( a ) } }
    jobs  = names.flat_map { |n| VERSIONS.select { |l, _| (CASES[n][:versions] || VERSIONS.keys).include?( l ) }.map { |l, ced| [n, l, ced] } }
    queue, results = Queue.new, {}
    jobs.each { |j| queue << j }
    queue.close
    Array.new( Integer( ENV['JOBS'] || Etc.nprocessors ) ) { Thread.new { while (j = queue.pop) do results[j.first( 2 )] = execute( *j ) end } }.each( &:join )
    names.each do |n|
      puts "", "## #{n}"
      VERSIONS.keys.map { |l| [l, results[[n, l]]] }.reject { |_, r| r.nil? }.group_by( &:last ).each do |result, labels|
        puts "  [#{labels.map( &:first ).join( ', ' )}]", result.flatten.map { |l| "    #{l}" }
      end
    end
  end
end
at_exit { Harness.main( ARGV ) if $ERROR_INFO.nil? || true } if ENV['HARNESS_AUTO'] != '0'
