# directives.rb [only]   Step 2. BEFORE and AFTER are two Ceedling trees, W an empty directory.
# Each row: a name, the directive's argument as the test holds it, the path today's reading gives,
# and the path C's reading gives (nil for none). The file at each says which one was compiled.
require 'fileutils'; require 'open3'
BEFORE, AFTER, W = ENV.values_at( 'BEFORE', 'AFTER', 'W' )
ROWS = [
  ['plain',        '"%sdrv/who.%s"',            'drv/who', 'drv/who'],
  ['doubled',      '"%sdrv\\\\who.%s"',         'drv/who', 'drv/who'],
  ['\\d',          '"%sgen\\drv/who.%s"',       'gen/drv/who', nil],
  ['\\f',          '"%sgen\\files/who.%s"',     'gen/files/who', nil],
  ['\\t',          '"%sgen\\test/who.%s"',      'gen/test/who', nil],
  ['\\w',          '"%sdrv\\who.%s"',           'drv/who', nil],
  ['quote',        '"%sdrv\\"q/who.%s"',        'drv/"q/who', 'drv"q/who'],
  ['hex',          '"%sdrv\\x41.%s"',           'drv/x41', 'drvA'],
  ['hex after /',  '"%sdrv/\\x41.%s"',          'drv/x41', 'drv/A'],
  ['octal',        '"%sdrv/\\101.%s"',          'drv/101', 'drv/A'],
  ['hex dir',      '"%sgen\\x86/who.%s"',       'gen/x86/who', nil],
  ['octal dir',    '"%sgen\\2000/who.%s"',      'gen/2000/who', nil],
  ['ucn',          '"%sdrv/\\u00e9.%s"',        'drv/u00e9', 'drv/é'],
  ['trigraph',     '"%sgen??/drv/who.%s"',      'gen??/drv/who', nil],
  ['trigraph \\\\','"%sgen??/??/drv/who.%s"',   'gen??/??/drv/who', 'gen/drv/who'],
  ['adjacent',     '"%sdrv/" "who.%s"',         'drv/who', 'drv/who'],
  ['macro',        'WHO_PATH',                  'drv/who', 'drv/who'],
  ['splice',       "\"%sdrv/w\\\nho.%s\"",      'drv/who', 'drv/who'],
  ['no quotes',    '%sdrv/who.%s',              'drv/who', 'drv/who'],
  ['u8 prefix',    'u8"%sdrv/who.%s"',          'drv/who', 'drv/who'],
  ['spaces',       '" %sdrv/who.%s "',          'drv/who', nil],
  ['-: \\d',       '"-:%sgen\\drv/who.%s"',     'gen/drv/who', nil],
].freeze

def project(dir, kind, literal, old, c, pre)
  src = kind == :source
  arg = src ? literal.gsub( '%s' ).with_index { |_, i| i.zero? ? 'src/' : 'c' } : literal.sub( '%s', 'hdr/' ).sub( /(who|\\x41|\\101|\\u00e9)\.%s/ ) { $1 == 'who' ? '' : $1 }.sub( %r{/( ?"|\z)} ) { $1 }
  arg = arg.sub( "w\\\nho.%s", "\\\n" ) unless src
  minus = literal.include?( '-:' )
  FileUtils.mkdir_p( %w[src test inc hdr].map { |d| "#{dir}/#{d}" } )
  File.write( "#{dir}/project.yml", <<~Y )
    :project:
      :build_root: build
      :use_test_preprocessor: :#{pre}
      :use_mocks: FALSE
      :use_partials: FALSE
    :paths:
      :test: ['test']
      :source: ['src/**']
      :include: ['inc']
  Y
  [[old, 'today'], [c, old == c ? 'both' : 'c']].each do |path, said|
    next if path.nil?
    file = src ? "#{dir}/src/#{path}.c" : "#{dir}/hdr/#{path.sub( %r{/who\z}, '' )}/who.h"
    FileUtils.mkdir_p( File.dirname( file ) )
    File.binwrite( file, src ? "const char* who(void){return \"#{said}\";}\n" : "#define who() \"#{said}\"\n" )
  end
  File.write( "#{dir}/inc/decl.h", "const char* who(void);\n" ) if src
  define = literal == 'WHO_PATH' ? "#define WHO_PATH \"#{src ? 'src/drv/who.c' : 'hdr/drv'}\"\n" : ''
  # A `-:` entry leaves out a file the header's own name pairs
  File.write( "#{dir}/inc/who.h", "const char* who(void);\n" ) if minus
  File.write( "#{dir}/test/test_a.c", <<~C )
    #include "unity.h"
    #{define}#{src ? "TEST_SOURCE_FILE(#{arg})" : "TEST_INCLUDE_PATH(#{arg})"}
    #include "#{src && !minus ? 'decl.h' : 'who.h'}"
    void setUp(void){} void tearDown(void){}
    void test_a(void){ TEST_MESSAGE(who()); }
  C
  return arg.gsub( "\n", '⏎' )
end

def build(tree, dir)
  out, status = Open3.capture2e( { 'BUNDLE_GEMFILE' => "#{tree}/Gemfile" }, 'timeout', '100', 'ruby', '-rbundler/setup', "#{tree}/bin/ceedling", 'test:all', chdir: dir )
  return out.scrub, status.exitstatus
end

jobs = %i[source include].product( ROWS, %w[none all] ).reject { |kind, row, pre| (pre == 'all' && !%w[doubled \\d adjacent macro].include?( row[0] )) || (kind == :include && row[0] == '-: \\d') }
jobs = jobs.select { |kind, row, pre| "#{kind} #{row[0]} #{pre}".include?( ARGV[0] ) } if ARGV[0]
lines = {}; queue = Queue.new; jobs.each_with_index { |job, i| queue << [i, job] }; queue.close
Array.new( (ENV['JOBS'] || 3).to_i ) { Thread.new do
  while (i, (kind, row, pre) = queue.pop)
    arg = nil
    told = [BEFORE, AFTER].each_with_index.map do |tree, v|
      dir = "#{W}/#{i}.#{v}"; arg = project( dir, kind, *row.drop( 1 ), pre )
      runs = Array.new( 2 ) { build( tree, dir ) }
      File.write( "#{dir}.log", runs.map( &:first ).join( "\n=====\n" ) )
      out, exit = runs.first
      said = out[/INFO: (\w+)/, 1]
      why  = out[/(?:EXCEPTION: |ERROR: |undefined reference to|fatal error:)[^\n]*/].to_s.sub( 'EXCEPTION: ', '' )[0, 150]
      (exit.zero? ? "builds, #{said}" : "stops: #{why}") + (runs.last.last == exit ? '' : " (run 2 exits #{runs.last.last})")
    end
    lines[i] = "| #{kind} | #{row[0]}#{' (pre)' if pre == 'all'} | `#{arg}` | #{told.join( ' | ' )} |"
  end
end }.each( &:join )
puts lines.sort.map( &:last )
