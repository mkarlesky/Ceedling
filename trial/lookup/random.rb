# Builds random projects with two Ceedling checkouts and compares what each test compiled and
# linked, beside whether it passed.
#
#   ruby trial/lookup/random.rb MASTER BRANCH OUTDIR [--runs 1000] [--first 1] [--seed 1459] [--jobs 4] [--keep]
#
# A project has two to four directories that hold a module named `uart`, or some of its files.
# One test names it in a Partial directive. The project's search paths, their spellings, its
# :files entries and the test's directives are drawn at random. A run's number and the seed
# give its project, so `--first N --runs 1 --keep` builds one again and leaves it in OUTDIR.
#
# The harness checks what the branch did against gcc itself. It asks gcc, with the -I options of
# the build's own compile, which header the module's text reaches.
#   - A Partial's header is master's, or gcc's where master stops for want of any file.
#   - gcc's header is recorded where the lookup finds none.
#   - The "wrong module" notice comes exactly where gcc reads another file, and names both.
#   - The notice's advice, once followed, brings in the header it names and keeps a source.
require 'yaml'; require 'json'; require 'open3'; require 'fileutils'; require 'optparse'

opts = { runs: 1000, first: 1, seed: 1459, jobs: 4, keep: false }
OptionParser.new do |o|
  %i[runs first seed jobs].each { |key| o.on( "--#{key} N", Integer ) { |value| opts[key] = value } }
  o.on( '--keep' ) { opts[:keep] = true }
end.parse!
MASTER, BRANCH, OUT = ARGV.map { |dir| File.expand_path( dir ) }
GCC  = ENV.fetch( 'LOOKUP_GCC', '/usr/bin/gcc' )
HERE = __dir__
KEEP = opts[:keep]
FileUtils.mkdir_p( [File.join( OUT, 'bin' ), File.join( OUT, 'cache' )] )
FileUtils.cp( File.join( HERE, 'gcc_shim.sh' ), File.join( OUT, 'bin/gcc' ) ); File.chmod( 0o755, File.join( OUT, 'bin/gcc' ) )

DIRS  = %w[src src/drivers lib/drivers lib src/a/drivers src/b/drivers vendor/src/drivers vendor/drivers inc/drivers].freeze
TREES = %w[src lib vendor inc].freeze

# One random project, from its own generator
class Project
  attr_reader :files, :config, :directives, :include, :about

  def initialize(random)
    @r    = random
    @dirs = DIRS.shuffle( random: @r ).first( 2 + @r.rand( 3 ) )
    @apart = chance( 0.5 )  # Whether each module has function names of its own
    @files = {}
    @dirs.each_with_index { |dir, index| add_module( dir, index ) }
    @files.merge!( 'src/app.h' => "int app(void);\n", 'src/app.c' => "#include \"app.h\"\nint uart_read(void);\nint app(void) { return uart_read(); }\n" )
    @include = include_paths
    draw_test
    @config = { paths: { test: ['test/**'], source: source_paths, include: @include }, files: file_entries }.reject { |_, value| value.empty? }
  end

  def write(app, checkout, include: @include, directives: @directives)
    @files.each { |path, text| put( app, path, text ) }
    put( app, 'test/test_uart.c', test_text( directives ) )
    base = { project: { which_ceedling: checkout, build_root: 'build', use_mocks: true, use_partials: true, use_backtrace: :none,
                        use_test_preprocessor: @fallback ? :none : :all, test_threads: 1, compile_threads: 2 },
             cmock: { mock_prefix: 'mock_' }, extension: { header: ['.h', '.hpp'] }, plugins: { enabled: ['report_tests_pretty_stdout'] } }
    config = base.merge( @config ).merge( paths: @config[:paths].merge( include: include ) )
    put( app, 'project.yml', YAML.dump( config ).gsub( '%{app}', app ) )
  end

  private

  def chance(odds)
    return @r.rand < odds
  end

  def pick(list)
    return list[@r.rand( list.length )]
  end

  def put(app, path, text)
    full = File.join( app, path ); FileUtils.mkdir_p( File.dirname( full ) ); File.write( full, text )
  end

  # A module's header, source, or both. Its functions answer with its index.
  def add_module(dir, index)
    has_header = (dir.start_with?( 'inc' ) or chance( 0.85 ))
    has_source = dir.start_with?( 'inc' ) ? false : (!has_header or chance( 0.8 ))
    ext        = chance( 0.15 ) ? '.hpp' : '.h'
    typed      = chance( 0.35 )
    own        = @apart ? "int uart_own_#{index}(void);\n" : ''
    if has_header
      body  = "#{"typedef struct { int n; } uart_t;\n" if typed}#{'static inline int uart_half(int n) { return n / 2; }' if chance( 0.2 )}\nint uart_read(void);\n#{own}"
      guard = pick( %w[guard guard guard once none] )
      text  = { 'guard' => "#ifndef UART_#{index}_H\n#define UART_#{index}_H\n#{body}#endif\n", 'once' => "#pragma once\n#{body}", 'none' => body.sub( /typedef.*\n/, '' ) }[guard]
      @files["#{dir}/uart#{ext}"] = text
      typed = false if guard == 'none'
    end
    return unless has_source

    included = has_header && (typed or chance( 0.7 )) ? "#include \"#{pick( ["uart#{ext}", "uart#{ext}", "#{dir}/uart#{ext}"] )}\"\n" : ''
    typed    = false if included.empty?
    main     = @apart && index.positive? ? "int uart_own_#{index}(void)" : 'int uart_read(void)'
    main     = 'int uart_read(void)' unless @apart
    @files["#{dir}/uart.c"] = "#{included}static int uart_k(#{typed ? 'uart_t *u' : 'int n'}) { return #{typed ? 'u->n' : 'n'} + #{index}; }\n#{main} { return #{index}; }\n"
  end

  def spelled(path)
    return pick( [path, path, path, path, "./#{path}", "%{app}/#{path}"] )
  end

  def include_paths
    trees = @dirs.map { |dir| dir.split( '/' ).first }.uniq
    pool  = trees.flat_map { |tree| [tree, "#{tree}/**", "#{tree}/**"] } + @dirs + ['.', '.']
    return pool.shuffle( random: @r ).first( 1 + @r.rand( 4 ) ).uniq.map { |path| path == '.' ? '.' : spelled( path ) }
  end

  def source_paths
    return (TREES & (@dirs.map { |dir| dir.split( '/' ).first } + ['src'])).shuffle( random: @r ).map { |tree| spelled( "#{tree}/**" ) }
  end

  # A header or source taken away from, or added to, what :paths collects
  def file_entries
    headers, sources = [/uart\.h/, /uart\.c/].map { |name| @files.keys.grep( name ) }
    entries = {}
    entries[:include] = ["#{pick( ['-:', '-:', '+:'] )}#{spelled( pick( headers ) )}"] if chance( 0.25 ) and headers.any?
    entries[:source]  = ["#{pick( ['-:', '-:', '+:'] )}#{spelled( pick( sources ) )}"] if chance( 0.1 ) and sources.any?
    return entries
  end

  def draw_test
    dir       = pick( @dirs )
    segments  = dir.split( '/' )
    named     = chance( 0.25 ) ? nil : segments.last( chance( 0.4 ) ? 1 : 1 + @r.rand( segments.length ) ).join( '/' )
    named     = "./#{named}" if named and chance( 0.1 )
    form      = pick( %w[public public private all module mock mock both] )
    @fallback = chance( 0.12 )
    @directives = []
    @directives << "TEST_INCLUDE_PATH(\"#{pick( @dirs + ['.', segments.first] )}\")" if chance( 0.25 )
    @directives << partials( form, named )
    @directives << "#include \"#{pick( ['uart.h', "#{segments.last}/uart.h", "#{dir}/uart.h"] )}\"" if chance( 0.15 )
    @directives << "TEST_SOURCE_FILE(\"#{dir}/uart.c\")" if chance( 0.05 ) and @files.key?( "#{dir}/uart.c" )
    @directives = @directives.flatten
    @body = body( form )
    @about = "#{form} #{named || 'bare'}"
  end

  def partials(form, named)
    call = ->(macro, *rest) { "#{macro}#{'_AT' if named}(#{[named, 'uart', *rest].compact.join( ', ' )})" }
    case form
    when 'public'  then "#include #{call.( 'TEST_PARTIAL_PUBLIC_MODULE' )}"
    when 'private' then "#include #{call.( 'TEST_PARTIAL_PRIVATE_MODULE' )}"
    when 'all'     then "#include #{call.( 'TEST_PARTIAL_ALL_MODULE' )}"
    when 'module'  then ["#include #{call.( 'TEST_PARTIAL_MODULE' )}", call.( 'TEST_PARTIAL_CONFIG', 'uart_k' )]
    when 'mock'    then ['#include TEST_PARTIAL_PUBLIC_MODULE(app)', "#include #{call.( 'MOCK_PARTIAL_PUBLIC_MODULE' )}"]
    when 'both'    then ["#include #{call.( 'TEST_PARTIAL_PRIVATE_MODULE' )}", "#include #{call.( 'MOCK_PARTIAL_PUBLIC_MODULE' )}"]
    end
  end

  # Passes whichever module it reached, since the comparison tells them apart
  def body(form)
    calls_mock = 'uart_read_ExpectAndReturn(9);'
    return "#{calls_mock} TEST_ASSERT_EQUAL(9, app());" if form == 'mock'
    return '' if form == 'both'
    return 'TEST_ASSERT_TRUE(uart_read() >= 0);' if form == 'public' and !@apart
    return '' if form == 'public' or chance( 0.3 )

    return 'TEST_ASSERT_NOT_NULL(uart_k);'
  end

  def test_text(directives)
    return "#include \"unity.h\"\n#include \"ceedling.h\"\n#{directives.join( "\n" )}\nvoid setUp(void) {}\nvoid tearDown(void) {}\nvoid test_uart(void) { #{@body} }\n"
  end
end

# Builds a project with one checkout, and gathers what it did
def build(app, project, checkout, **changes)
  project.write( app, checkout, **changes )
  dump, commands = %w[dump.txt commands.txt].map { |name| File.join( app, name ) }
  env = { 'PATH' => "#{OUT}/bin:#{ENV['PATH']}", 'CEEDLING_DECORATORS' => '0', 'LOOKUP_DUMP' => dump, 'LOOKUP_COMMANDS' => commands,
          'LOOKUP_CACHE' => File.join( OUT, 'cache' ), 'LOOKUP_GCC' => GCC }
  out, status = Open3.capture2e( env, 'ruby', '-r', File.join( HERE, 'dump.rb' ), File.join( checkout, 'bin/ceedling' ), 'test:all', chdir: app )
  out   = out.dup.force_encoding( 'UTF-8' ).scrub.gsub( app, '' ).gsub( checkout, '' )
  lines = File.exist?( commands ) ? File.readlines( commands, encoding: 'UTF-8' ) : []
  parts = Dir.glob( File.join( app, 'build/test/partials/**/*.[ch]' ) ).to_h { |file| [file.delete_prefix( app ), File.read( file )] }
  return {
    pass: status.success? && out.match?( /^PASSED:\s+1/ ), out: out, partials: parts,
    configs: File.exist?( dump ) ? File.readlines( dump ).map { |line| JSON.parse( line, symbolize_names: true ) } : [],
    compiled: lines.filter_map { |line| line[/ -c (\S+\.c) -o/, 1] }.map { |file| file.delete_prefix( "#{app}/" ) }.sort,
    linked: lines.reject { |line| line.include?( ' -c ' ) or line.include?( ' -E' ) }.flat_map { |line| line.scan( /\S+\.o\b/ ) }.map { |file| file.delete_prefix( "#{app}/" ) }.sort,
    searched: lines.max_by { |line| line.scan( /-I/ ).length }.to_s.scan( /-I(\S+)/ ).flatten.reject { |path| path.start_with?( 'build/' ) }.uniq
  }
end

# What gcc reads for `text` through a build's own search paths, as an absolute path, or nil
def gcc_reads(app, text, paths)
  out, status = Open3.capture2e( GCC, '-M', '-x', 'c', *paths.map { |path| "-I#{path}" }, '-', stdin_data: "#include <#{text}>\n", chdir: app )
  return nil unless status.success?

  return out.gsub( "\\\n", ' ' ).split.select { |word| word.end_with?( text ) }.map { |file| File.expand_path( file, app ) }.first
end

def place(app, path)
  return path && File.expand_path( path, app )
end

# The advice of a notice, followed: the new directives and :include, or nil for no advice
def follow(notice, project)
  advice = notice[/^To use .*$/] or return nil
  added  = advice.include?( "add '.' to" ) ? project.include + ['.'] : project.include
  if (words = advice.match( /write '([^']+)' for '([^']+)'/ ))
    lines = project.directives.map { |line| line.sub( %r{(PARTIAL_\w+_AT)\((?:\./)?#{Regexp.escape( words[2] )},} ) { "#{Regexp.last_match( 1 )}(#{words[1]}," } }
  else
    words = advice.match( /as in \w+_AT\((.+), uart\)/ )
    lines = project.directives.map { |line| line.sub( /(PARTIAL_\w+)\(uart\b/ ) { "#{Regexp.last_match( 1 )}_AT(#{words[1]}, uart" } }
  end
  return { directives: lines, include: added }
end

# Rules the branch breaks, by the plain reading at the top of this file
def broken_rules(app, project, old, new)
  now    = new[:configs].find { |config| File.basename( config[:module] ) == 'uart' }
  before = old[:configs].find { |config| File.basename( config[:module] ) == 'uart' }
  notice = new[:out][/^NOTICE: 'test[^\n]*the wrong module.*?(?=^\S[^\n]*\n-----|\nPreprocessing|\z)/m]
  return new[:out].include?( 'names no header or source file' ) ? [] : (before ? ['no module resolved'] : []) if now.nil?

  rules = []
  texts = ['.h', '.hpp'].map { |ext| "#{now[:module]}#{ext}" }
  reads = texts.to_h { |text| [text, gcc_reads( app, text, new[:searched] )] }
  first = reads.values.compact.first
  if before and before[:header]
    rules << 'header differs from master' if now[:header] != before[:header]
  elsif now[:header]
    rules << 'header taken beside a source' if now[:source]
    rules << 'header is not the one gcc reads' if place( app, now[:header] ) != first
  end
  rules << "searched header #{now[:searched].inspect}, gcc reads #{first.inspect}" if now[:header].nil? and place( app, now[:searched] ) != first
  rules << 'source differs from master' if before and now[:source] != before[:source]
  if now[:header]
    read  = reads[now[:module] + File.extname( now[:header] )]
    other = read && read != place( app, now[:header] )
    rules << "notice missing, gcc reads #{read}" if other and notice.nil?
    rules << 'notice where gcc reads the same header' if !other and notice
    rules << 'notice names other files' if other and notice and !(notice.include?( "uses '#{now[:header]}'" ) and place( app, notice[/would read '([^']+)'/, 1] ) == read)
  end
  return rules + advice_rules( app, project, notice, now )
end

def advice_rules(app, project, notice, now)
  changes = notice && follow( notice, project )
  return [] if changes.nil?

  FileUtils.rm_rf( app )
  after = build( app, project, BRANCH, **changes )
  found = after[:configs].find { |config| File.basename( config[:module] ) == 'uart' }
  return ['advice stops the build'] if found.nil?

  rules = []
  rules << 'advice brings in another header' if place( app, found[:header] || found[:searched] ) != place( app, notice[/^To use '([^']+)'/, 1] )
  rules << 'advice loses the source' if now[:source] and found[:source].nil?
  rules << 'advice leaves the notice' if after[:out].include?( 'the wrong module' )
  return rules
end

def compare(old, new)
  kind = [old, new].map { |result| result[:pass] ? 'ok' : 'FAIL' }.join( '->' )
  diff = %i[compiled linked].flat_map do |set|
    next [] unless old[:pass] and new[:pass]

    [(new[set] - old[set]).map { |file| "#{set} +#{file}" }, (old[set] - new[set]).map { |file| "#{set} -#{file}" }].flatten
  end
  diff << 'generated Partials differ' if old[:partials] != new[:partials] and old[:partials].any?
  if kind == 'FAIL->FAIL'
    errors = [old, new].map { |result| result[:out][/^.*(?:error:|undefined reference|multiple definition|EXCEPTION:).*$/].to_s.gsub( %r{\S*/}, '' )[0, 110] }
    diff << "error #{errors.join( ' => ' )}" if errors.first != errors.last
  end
  return [kind, diff]
end

queue = Queue.new; opts[:runs].times { |n| queue << (opts[:first] + n) }; opts[:jobs].times { queue << nil }
rows  = Queue.new
Array.new( opts[:jobs] ) do
  Thread.new do
    while (n = queue.pop)
      project = Project.new( Random.new( (opts[:seed] * 1_000_003) + n ) )
      app     = File.join( OUT, "p#{n}", 'app' )
      results = [MASTER, BRANCH].map do |checkout|
        FileUtils.rm_rf( app )
        result = build( app, project, checkout )
        if KEEP
          copy = File.join( OUT, "p#{n}", checkout == MASTER ? 'master' : 'branch' )
          FileUtils.rm_rf( copy ); FileUtils.cp_r( app, copy ); File.write( File.join( copy, 'log.txt' ), result[:out] )
        end
        result
      end
      rules = broken_rules( app, project, *results )
      kind, diff = compare( *results )
      rows << { run: n, about: project.about, kind: kind, diff: diff, rules: rules, notice: results.last[:out].include?( 'the wrong module' ),
                advice: results.last[:out].match?( /^To use '/ ), searched: results.last[:configs].any? { |config| config[:searched] }, config: results.last[:configs] }
      FileUtils.rm_rf( File.join( OUT, "p#{n}" ) ) unless KEEP
    end
  end
end.each( &:join )

list = Array.new( rows.size ) { rows.pop }.sort_by { |row| row[:run] }
File.write( File.join( OUT, "results-#{opts[:first]}.json" ), JSON.pretty_generate( list ) )
list.each { |row| puts "#{row[:run]} #{row[:kind]} [#{row[:about]}] #{row[:diff].join( '; ' )}#{" RULES: #{row[:rules].join( '; ' )}" if row[:rules].any?}" if row[:diff].any? or row[:rules].any? or row[:kind] !~ /\A(\w+)->\1\z/ }
puts "seed #{opts[:seed]}, runs #{opts[:first]} to #{opts[:first] + opts[:runs] - 1}: #{list.map { |row| row[:kind] }.tally}, " \
     "#{list.count { |row| row[:notice] }} notices, #{list.count { |row| row[:advice] }} with advice, #{list.count { |row| row[:searched] }} searched headers, #{list.count { |row| row[:rules].any? }} broken rules"
