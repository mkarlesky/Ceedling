# Follows the advice of the "wrong module" notice in real projects, word for word.
#
#   ruby trial/lookup/advice.rb CHECKOUT OUTDIR [CHECKOUT_AFTER]
#
# CHECKOUT_AFTER builds the project once the advice is followed. A Partial whose header only the
# compiler's search finds needs the second form, so it can be a checkout that has one.
#
# Each project is built once. The notice's last line is then read as a reader would read it:
# the directory it names is written into each Partial directive for the module, and `.` joins
# :paths ↳ :include where the line says so. The second build must pass, with no such notice.
require 'yaml'; require 'open3'; require 'fileutils'

CHECKOUT, OUT, after_checkout = ARGV
AFTER = after_checkout || CHECKOUT
FileUtils.mkdir_p( OUT )

def header(k)
  "#ifndef SENSOR_H\n#define SENSOR_H\n#define SENSOR_K #{k}\ntypedef struct { int v; } sensor_t;\nint sensor_read(void);\n#{"int sensor_new(void);\n" if k == 2}#endif\n"
end

def source(k, asks)
  "#include \"sensor.h\"\nstatic int sensor_k(sensor_t *s) { return s->v + #{k}; }\n" \
  "int sensor_read(void) { return #{k}; }\n#{"static int sensor_ask(void) { return sensor_read(); }\n" if asks}#{"int sensor_new(void) { return 3; }\n" if k == 2}"
end

# The app includes its driver by the text the compiler joins, which a bare module name shortens
def app(bare)
  { 'src/app.h' => "int app(void);\n",
    'src/app.c' => "#include \"app.h\"\n#include \"#{'drivers/' unless bare}sensor.h\"\nint app(void) { return sensor_new(); }\n" }
end

READ  = 'void test_a(void) { TEST_ASSERT_EQUAL(2, sensor_read()); }'
K     = 'void test_a(void) { sensor_t s = { 0 }; TEST_ASSERT_EQUAL(2, sensor_k(&s)); }'
MOCK  = 'void test_a(void) { sensor_new_ExpectAndReturn(9); TEST_ASSERT_EQUAL(9, app()); }'
ASK   = 'void test_a(void) { sensor_t s = { 0 }; sensor_read_ExpectAndReturn(9); TEST_ASSERT_EQUAL(9, sensor_ask()); TEST_ASSERT_EQUAL(2, sensor_k(&s)); }'
TESTED_APP = '#include TEST_PARTIAL_PUBLIC_MODULE(app)'

# name => the directives, with (@) for a macro's module arguments and @_AT for its suffix, then the test
FORMS = {
  'test_public'  => [['#include TEST_PARTIAL_PUBLIC_MODULE@)'], READ],
  'test_private' => [['#include TEST_PARTIAL_PRIVATE_MODULE@)'], K],
  'test_all'     => [['#include TEST_PARTIAL_ALL_MODULE@)'], K],
  'test_module'  => [['#include TEST_PARTIAL_MODULE@)', 'TEST_PARTIAL_CONFIG@, sensor_k, sensor_read)'], K],
  'test_all_cfg' => [['#include TEST_PARTIAL_ALL_MODULE@)', 'TEST_PARTIAL_CONFIG@, -sensor_read)'], K],
  'mock_public'  => [[TESTED_APP, '#include MOCK_PARTIAL_PUBLIC_MODULE@)'], MOCK],
  'mock_all'     => [[TESTED_APP, '#include MOCK_PARTIAL_ALL_MODULE@)'], MOCK],
  'mock_module'  => [[TESTED_APP, '#include MOCK_PARTIAL_MODULE@)', 'MOCK_PARTIAL_CONFIG@, sensor_new)'], MOCK],
  'both'         => [['#include TEST_PARTIAL_PRIVATE_MODULE@)', '#include MOCK_PARTIAL_PUBLIC_MODULE@)'], ASK]
}.freeze

# name => the module as the test names it, and :include. A bare name needs both directories searched.
LAYOUTS = {
  'dir_dot'    => ['_AT(drivers, sensor', ['lib/drivers', 'src']],
  'dir_joins'  => ['_AT(drivers, sensor', ['lib/drivers', 'src', '.']],
  'dir_listed' => ['_AT(drivers, sensor', ['lib/drivers', 'src', 'src/drivers']],
  'dir_slash'  => ['_AT(./drivers, sensor', ['lib/drivers', 'src']],
  'bare_dot'   => ['(sensor', ['lib', 'src/drivers', 'src', 'lib/drivers']],
  'bare_joins' => ['(sensor', ['lib', 'src/drivers', 'src', 'lib/drivers', '.']]
}.freeze

def write(dir, files)
  files.each { |path, text| full = File.join( dir, path ); FileUtils.mkdir_p( File.dirname( full ) ); File.write( full, text ) }
end

def build(dir, include, checkout)
  config = {
    project: { which_ceedling: checkout, build_root: 'build', use_mocks: true, use_partials: true, use_backtrace: :none, use_test_preprocessor: :all },
    paths: { test: ['test/**'], source: ['lib/**', 'src/**'], include: include },
    cmock: { mock_prefix: 'mock_' }, plugins: { enabled: ['report_tests_pretty_stdout'] }
  }
  write( dir, 'project.yml' => YAML.dump( config ) )
  FileUtils.rm_rf( File.join( dir, 'build' ) )
  out, status = Open3.capture2e( { 'CEEDLING_DECORATORS' => '0' }, 'ruby', File.join( checkout, 'bin/ceedling' ), 'test:all', chdir: dir )
  return out.dup.force_encoding( 'UTF-8' ).scrub, status.success? && out.match?( /^PASSED:\s+1/ )
end

# The directives and :include with the notice's last line done, or nil where it can't be followed
def follow(advice, directives, include)
  added = advice.include?( "add '.' to :paths" ) ? include + ['.'] : include
  if (words = advice.match( /write '([^']+)' for '([^']+)' in each Partial directive/ ))
    return [directives.map { |line| line.sub( %r{\((?:\./)?#{Regexp.escape( words[2] )},} ) { "(#{words[1]}," } }, added]
  elsif (words = advice.match( /`_AT` form of each Partial directive for this module, as in \w+_AT\((.+), (\w+)\)/ ))
    return [directives.map { |line| line.sub( /(\w+)\(#{words[2]}\b/ ) { "#{Regexp.last_match( 1 )}_AT(#{words[1]}, #{words[2]}" } }, added]
  end
end

jobs  = Queue.new
LAYOUTS.each { |layout, how| FORMS.each { |form, what| jobs << ["#{layout}.#{form}", *how, *what] if layout != 'dir_slash' or form == 'test_module' } }
4.times { jobs << nil }
rows = Queue.new
Array.new( 4 ) do
  Thread.new do
    while (job = jobs.pop)
      name, spelled, include, directives, test = job
      dir = File.join( OUT, name ); FileUtils.rm_rf( dir )
      directives = directives.map { |line| line.sub( '@', spelled ) }
      write( dir, app( name.start_with?( 'bare' ) ).merge( 'lib/drivers/sensor.h' => header( 1 ), 'lib/drivers/sensor.c' => source( 1, test == ASK ), 'src/drivers/sensor.h' => header( 2 ), 'src/drivers/sensor.c' => source( 2, test == ASK ) ) )
      file = ->(lines) { "#include \"unity.h\"\n#include \"ceedling.h\"\n#{lines.join( "\n" )}\nvoid setUp(void) {}\nvoid tearDown(void) {}\n#{test}\n" }
      write( dir, 'test/test_sensor.c' => file.( directives ) )
      before, = build( dir, include, CHECKOUT )
      notice  = before[/^.*NOTICE: 'test.*?the wrong module.*?^To use [^\n]*$/m]
      changed = notice && follow( notice.lines.last, directives, include )
      ok = false
      if changed
        write( dir, 'test/test_sensor.c' => file.( changed.first ) )
        after, passed = build( dir, changed.last, AFTER )
        ok = passed && !after.include?( 'the wrong module' )
        File.write( File.join( dir, 'after.txt' ), after )
      end
      File.write( File.join( dir, 'before.txt' ), before )
      rows << [name, ok ? 'pass' : 'FAIL', notice ? notice[/may (.* uses) /, 1] : 'no notice', notice ? notice.lines.last.strip : '']
    end
  end
end.each( &:join )
list = Array.new( rows.size ) { rows.pop }.sort
list.each { |row| puts row.join( ' | ' ) }
puts "#{list.count { |row| row[1] == 'pass' }} of #{list.length} pass"
