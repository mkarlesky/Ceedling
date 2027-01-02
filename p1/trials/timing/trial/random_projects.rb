# Step 6. Small random projects on both versions, compared list by list, in order, with what
# each build compiles and links.
#   BASE=<checkout> ruby trial/random_projects.rb [count] [seed]
# PLANT=1 compares a copy of the prototype with one line broken, to see the script report it.
# ONLY='atom,atom' TASKS='test:all' shows one project in full.
require 'json'
require 'set'
require_relative 'project'

COUNT = Integer( ARGV[0] || 300 )
SEED  = Integer( ARGV[1] || 1 )
KEYS  = %w[test source support include libraries test_toolchain_include release_toolchain_include].freeze

def header(name) = "int #{name}(void);\n"
def source(name) = "#include \"#{name}.h\"\nint #{name}(void) { return 1; }\n"

FILES = Trial.mod( 'a' ).merge( Trial.mod( 'b' ), Trial.main( 'a', 'b' ), Trial.mod( 'c', src: 'src/sub', test: 'test/sub' ) ).merge(
  'extra/x.c' => source( 'x' ), 'extra/x.h' => header( 'x' ), 'extra/note.txt' => 'x', 'real/r.c' => source( 'r' ), 'real/r.h' => header( 'r' ), 'inc/i.h' => "#define I 1\n",
  'support/help.c' => "int help(void) { return 0; }\n", 'support/help.h' => "int help(void);\n", 'other/test_o.c' => Trial::TEST.call( 'a' ).sub( 'test_a', 'test_o' )
).freeze

# Ruby each hook may run. Each one is safe to run again.
ACTS = {
  'writes a source'  => "File.write( 'src/g.c', %q(#{source( 'g' )}) ); File.write( 'src/g.h', %q(#{header( 'g' )}) )",
  'writes a test'    => "File.write( 'test/test_g.c', File.read( 'test/test_a.c' ).gsub( 'test_a', 'test_g' ) )",
  'writes a dir'     => "FileUtils.mkdir_p( 'src/new' ); File.write( 'src/new/n.c', %q(#{source( 'n' )}) ); File.write( 'src/new/n.h', %q(#{header( 'n' )}) )",
  'writes in build'  => "FileUtils.mkdir_p( 'build/gen' ); File.write( 'build/gen/k.c', %q(#{source( 'k' )}) ); File.write( 'build/gen/k.h', %q(#{header( 'k' )}) )",
  'deletes a test'   => "FileUtils.rm_f( 'test/test_b.c' )",
  'deletes a source' => "FileUtils.rm_f( ['src/sub/c.c', 'src/sub/c.h', 'test/sub/test_c.c'] )",
  'renames a source' => "FileUtils.mv( 'src/sub/c.c', 'src/sub/d.c' ) if File.exist?( 'src/sub/c.c' ) && !File.exist?( 'test/sub/test_c.c' )",
  'renames a header' => "(FileUtils.mv( 'src/sub/c.h', 'src/sub/e.h' ); FileUtils.rm_f( ['src/sub/c.c', 'test/sub/test_c.c'] )) if File.exist?( 'src/sub/c.h' )",
  'renames a test'   => "FileUtils.mv( 'test/test_b.c', 'test/test_h.c' ) if File.exist?( 'test/test_b.c' )"
}.freeze
SIGNATURE = { 'setup' => '', 'pre_build' => '_t', 'pre_test_build' => '_c, _t', 'pre_release_build' => '_t' }.freeze

def dep(name, dir, more = {}) = { name: name, paths: { fetch: dir, source: dir, build: dir, artifact: dir }, fetch: { method: :none }, build: [], artifacts: { includes: ["#{name}.h"], source: ['./'] } }.merge( more )
def makes(name) = ["ruby -e \"File.write('#{name}.h', 'int #{name}(void);'); File.write('#{name}.c', 'int #{name}(void) { return 1; }')\""]

ATOMS = {}
def atom(name, **does) = ATOMS[name] = does

{ "'src'" => ['src'], "'./src/**'" => ['./src/**'], "'src/*'" => ['src/*'], "'src/'" => ['src/'], "'src/**/'" => ['src/**/'], 'src twice' => ['src/**', 'src'], "'src/{sub,.}'" => ['src', 'src/{sub,nope}'] }
  .each { |name, list| atom( "source as #{name}", slot: [:paths, :source, list] ) }
{ "'./test/**'" => ['./test/**'], "'test/*'" => ['test', 'test/*'], "'test/'" => ['test/'], 'two entries' => ['test/sub', 'test'] }.each { |name, list| atom( "test as #{name}", slot: [:paths, :test, list] ) }

[[:source, '-:src/sub'], [:source, '-:./src/sub/'], [:source, 'extra'], [:source, './extra/'], [:source, 'link'], [:source, 'link/**'], [:source, 'real'], [:source, 'src/../extra'], [:source, '$P/extra'], [:source, 'dangling/..'],
 [:include, 'inc'], [:include, '-:src/sub'], [:include, 'link'], [:include, 'extra'], [:include, './src'], [:support, 'support'], [:test, '-:test/sub'], [:test, 'src'], [:test, 'other'], [:libraries, 'extra'],
 [:test_toolchain_include, 'inc'], [:release_toolchain_include, 'inc']].each { |key, entry| atom( "paths #{key} #{entry}", paths: { key => [entry] } ) }
KEYS.each { |key| %w[nope nope/**].each { |entry| atom( "paths #{key} #{entry}", paths: { key.to_sym => [entry] }, miss: true ) } }
[[:source, 'src/zz*'], [:source, '-:nope'], [:source, '-:nope/**'], [:source, '-:src/zz*'], [:test, 'test/zz*'], [:include, '-:nope'], [:source, 'src/a.c'], [:source, 'gone']]
  .each { |key, entry| atom( "paths #{key} #{entry}", paths: { key => [entry] }, miss: true ) }

[[:source, 'extra/x.c'], [:source, 'extra/*.c'], [:source, '-:src/sub/c.c'], [:source, 'link/r.c'], [:source, './src/a.c'], [:test, 'other/test_o.c'], [:test, '-:test/test_b.c'], [:test, '-:./test/**/test_c.c'], [:include, 'inc/i.h'],
 [:include, '-:src/sub/c.h'], [:support, 'support/help.c'], [:source, 'extra/note.txt']].each { |key, entry| atom( "files #{key} #{entry}", files: { key => [entry] } ) }
[[:source, 'src/nope.c'], [:source, 'nope/*.c'], [:source, '-:src/nope.c'], [:source, '-:src/zz*.c'], [:source, 'extra'], [:test, 'test/test_nope.c'], [:test, '-:test/test_nope.c'], [:include, 'inc/nope.h'], [:support, 'support/nope.c'], [:support, 'nope/*.c']]
  .each { |key, entry| atom( "files #{key} #{entry}", files: { key => [entry] }, miss: true ) }

SIGNATURE.each_key { |hook| ACTS.each { |act, ruby| atom( "#{hook} #{act}", hook: [hook, ruby] ) } }
atom( "paths source build/gen, written by pre_build", hook: ['pre_build', ACTS['writes in build']], paths: { source: ['build/gen'], include: ['build/gen'] }, late: true )
atom( "files source src/g.c, written by pre_build", hook: ['pre_build', ACTS['writes a source']], files: { source: ['src/g.c'] }, late: true )
atom( "files source -:src/g.c, written by pre_build", hook: ['pre_build', ACTS['writes a source']], files: { source: ['-:src/g.c'] }, late: true )

atom( 'dependency, files there', deps: dep( 'p', 'third/p' ), add: { 'third/p/p.c' => source( 'p' ), 'third/p/p.h' => header( 'p' ) } )
atom( 'dependency, build makes files', deps: dep( 'q', 'third/q', build: makes( 'q' ) ), add: { 'third/q/keep' => '' } )
atom( 'dependency inside src, build makes files', deps: dep( 's', 'src/s', build: makes( 's' ) ), add: { 'src/s/keep' => '' } )
atom( 'dependency with no source artifact', deps: dep( 't', 'third/t', build: makes( 't' ), artifacts: { includes: ['t.h'] } ), add: { 'third/t/keep' => '' } )
atom( 'dependency with an include glob', deps: dep( 'u', 'third/u', build: makes( 'u' ), artifacts: { includes: ['**/*.h'], source: ['**/*.c'] } ), add: { 'third/u/keep' => '' } )
atom( 'dependency, -: takes a file of it', deps: dep( 'v', 'third/v', build: makes( 'v' ) ), add: { 'third/v/keep' => '' }, files: { source: ['-:third/v/v.c'] } )
atom( 'dependency, -: takes its directory', deps: dep( 'w', 'third/w', build: makes( 'w' ) ), add: { 'third/w/keep' => '' }, paths: { source: ['-:third/w'] } )
atom( 'dependency, :paths names it too', deps: dep( 'y', 'third/y', build: makes( 'y' ) ), add: { 'third/y/keep' => '' }, paths: { source: ['third/y'], include: ['third/y'] } )
atom( 'plugin drops a test in setup', hook: ['setup', '@ceedling[:configurator].redefine_element( :collection_all_tests, COLLECTION_ALL_TESTS.reject { |p| p.match?( /test_b/ ) } )'] )
atom( 'plugin adds a source in setup', hook: ['setup', "COLLECTION_ALL_SOURCE << 'extra/x.c'"] )

# FEATURES=<pattern> keeps only the features it matches
ATOMS.select! { |name, _| name.match?( Regexp.new( ENV['FEATURES'] ) ) } if ENV['FEATURES']

TASKS = ['test:all release', 'test:all release', 'test:all', 'release', 'release test:all', 'test:a', 'test:c test:all', 'test:all test:a', 'files:test files:source test:all', 'paths:source release', 'test:pattern[a] test:all',
         'test:path[sub]', 'release:compile:a.c', 'clean test:all', 'gen:mocks:all test:all', 'release:compile:b.c test:all'].freeze

# Last of the plugins, it writes down every list and every compile and link
RECORDER = <<~'RUBY'
  require 'ceedling/plugins/plugin'
  require 'json'
  class Recorder < Plugin
    def setup = @lock = Mutex.new
    def write(row) = @lock.synchronize { File.open( 'record.log', 'a' ) { |f| f.puts( row.to_json ) } }
    def lists(where)
      Object.constants.grep( /\ACOLLECTION_/ ).sort.each { |name| write( ['list', where, name.to_s.sub( 'COLLECTION_', '' ), Object.const_get( name ).to_a.map( &:to_s )] ) }
    end
    def pre_compile_execute(h) = write( ['compile', h[:context].to_s, h[:source].to_s, h[:search_paths].to_a] )
    def pre_link_execute(h) = write( ['link', h[:context].to_s, File.basename( h[:executable].to_s ), h[:objects].to_a] )
    def post_test_build(_c, _t) = lists( 'test' )
    def post_release_build(_t) = lists( 'release' )
  end
RUBY

def make(dir, names, without_missing: false)
  atoms = names.map { |name| ATOMS.fetch( name ) }
  files = FILES.merge( *atoms.filter_map { |a| a[:add] } )
  config = { project: { release_build: true }, plugins: { load_paths: ['plugins'], enabled: [] }, paths: { test: ['test/**'], source: ['src/**'], include: ['src/**'], support: [], libraries: [] }, files: {} }
  atoms.each { |a| config[a[:slot][0]][a[:slot][1]] = a[:slot][2].dup if a[:slot] }
  atoms.reject { |a| a[:miss] && without_missing }.each do |a|
    %i[paths files].each { |section| a.fetch( section, {} ).each { |key, entries| (config[section][key] ||= []).concat( entries.map { |e| e.sub( '$P', dir ) } ) } }
  end
  hooks = atoms.filter_map { |a| a[:hook] }.group_by( &:first ).transform_values { |list| list.map( &:last ) }
  unless hooks.empty?
    files['plugins/mine/lib/mine.rb'] = "require 'ceedling/plugins/plugin'\nclass Mine < Plugin\n#{hooks.map { |hook, acts| "def #{hook}(#{SIGNATURE[hook]})\n#{acts.join( "\n" )}\nend\n" }.join}end\n"
    config[:plugins][:enabled] << 'mine'
  end
  deps = atoms.filter_map { |a| a[:deps] }
  unless deps.empty?
    config[:dependencies] = { deps: deps }
    config[:plugins][:enabled] << 'dependencies'
  end
  files['plugins/recorder/lib/recorder.rb'] = RECORDER
  config[:plugins][:enabled] << 'recorder'
  config.delete( :files ) if config[:files].empty?
  Trial.write( dir, files, JSON.parse( config.to_json, symbolize_names: true ).tap { |c| c[:dependencies][:deps].each { |d| d[:fetch][:method] = :none } if c[:dependencies] } )
  File.symlink( 'real', File.join( dir, 'link' ) )
end

WARN = /WARNING|ERROR|EXCEPTION|NOTICE/
def observe(ced, names, tasks, **options)
  Dir.mktmpdir do |dir|
    dir = File.realpath( dir )
    make( dir, names, **options )
    Array.new( 2 ) do
      FileUtils.rm_f( File.join( dir, 'record.log' ) )
      out, code = Trial.run( ced, dir, *tasks.split )
      log  = File.join( dir, 'record.log' )
      rows = File.exist?( log ) ? File.readlines( log ).map { |line| JSON.parse( line.gsub( dir, '$P' ) ) } : []
      { code: code, out: Trial.stable( out.gsub( dir, '$P' ) ), rows: rows }
    end
  end
end

# What differs, each as [name, kind, entry]
def differences(before, after)
  return before.zip( after ).each_with_index.flat_map do |(b, a), index|
    run   = "run #{index + 1}"
    found = b[:code] == a[:code] ? [] : [[run, 'exit', "#{b[:code]} to #{a[:code]}"]]
    lists = ->(r) { r[:rows].select { |row| row[0] == 'list' }.group_by { |row| row[1..2] }.transform_values { |rows| rows.map( &:last ) } }
    bl, al = lists.( b ), lists.( a )
    (bl.keys | al.keys).each do |key|
      (0...[bl[key]&.size.to_i, al[key]&.size.to_i].max).each do |nth|
        x, y  = bl.dig( key, nth ), al.dig( key, nth )
        where = [run, *key].join( ' ' )
        next found << [where, x ? 'list gone' : 'list new', ''] if x.nil? || y.nil?
        next if x == y

        (x - y).each { |e| found << [where, 'lost', e] }
        (y - x).each { |e| found << [where, 'gained', e] }
        found << [where, 'order', ''] if (x & y) != (y & x)
        found << [where, 'repeats', ''] if (x - y).empty? && (y - x).empty? && x.size != y.size
      end
    end
    compiles = ->(r) { r[:rows].select { |row| row[0] == 'compile' }.map { |row| row[1..2].join( ' ' ) }.tally }
    bc, ac   = compiles.( b ), compiles.( a )
    (bc.keys | ac.keys).each { |k| found << ["#{run} compile", ac[k].to_i > bc[k].to_i ? 'gained' : 'lost', k] unless bc[k] == ac[k] }
    searched = ->(r) { r[:rows].select { |row| row[0] == 'compile' }.to_h { |row| [row[1..2], row[3]] } }
    bs, as   = searched.( b ), searched.( a )
    (bs.keys & as.keys).each { |k| found << ["#{run} -I of compile", 'differs', "#{k.join( ' ' )}: #{bs[k] - as[k]} #{as[k] - bs[k]}#{' order' if (bs[k] & as[k]) != (as[k] & bs[k])}"] unless bs[k] == as[k] }
    links = ->(r) { r[:rows].select { |row| row[0] == 'link' }.to_h { |row| [row[1..2].join( ' ' ), row[3]] } }
    bk, ak = links.( b ), links.( a )
    (bk.keys | ak.keys).each { |k| found << ["#{run} link", bk[k].nil? ? 'gained' : ak[k].nil? ? 'lost' : 'differs', k] unless bk[k] == ak[k] }
    words = ->(r) { r[:out].lines.grep( WARN ).map( &:strip ).uniq }
    (words.( b ) - words.( a )).each { |line| found << ["#{run} says", 'gone', line] }
    (words.( a ) - words.( b )).each { |line| found << ["#{run} says", 'new', line] }
    found
  end
end

# Projects differ in their spellings, so a cause is recognized by file name
def shape(item) = [item[0], item[1], item[2].to_s.gsub( %r{[^\s:`'"\[\],]*/}, '' )]

PLANTED = ENV['PLANT'] && Dir.mktmpdir.tap do |copy|
  system( "tar -C '#{Trial::PROTO}' --exclude=./.git --exclude=./build -cf - . | tar -C '#{copy}' -xf -", exception: true )
  path = File.join( copy, 'lib/ceedling/paths/collectinator.rb' )
  text = File.read( path )
  # Planted: a project's last header goes missing when a project names more than three
  changed = text.sub( "    @steps.each {", "    hash[:collection_all_headers] = PathList.new( hash[:collection_all_headers].to_a[0..-2] ) if hash[:collection_all_headers].size > 3\n    @steps.each {" )
  raise 'plant' if changed == text

  File.write( path, changed )
  at_exit { FileUtils.rm_rf( copy ) }
end
AFTER = PLANTED || Trial::PROTO

def compare(names, tasks)
  missing = names.any? { |name| ATOMS[name][:miss] }
  before  = observe( Trial::BASE, names, tasks, without_missing: missing )
  after   = observe( AFTER, names, tasks )
  found   = differences( before, after )
  # A missing entry is compared with the same project without it, so its warning is no difference
  found.reject! { |item| missing && item[1] == 'new' && item[0].end_with?( 'says' ) && item[2].match?( /:(paths|files) ↳/ ) }
  return [found, before, after]
end

if ENV['ONLY']
  names = ENV['ONLY'].split( '|' )
  tasks = ENV['TASKS'] || TASKS[0]
  found, before, after = compare( names, tasks )
  found.each { |item| puts item.join( ' | ' ) }
  before.zip( after ).each_with_index { |(b, a), i| puts "=== before, run #{i + 1}, exit #{b[:code]}", b[:out], "=== after, run #{i + 1}, exit #{a[:code]}", a[:out] } if ENV['FULL']
  exit
end

known = []
start = Time.now
tick  = ->(text) { warn "#{(Time.now - start).round} s: #{text}" }

# Each feature alone first, so a difference in a mixed project can be put down to one
singles = Trial.each_parallel( [[]] + ATOMS.keys.map { |name| [name] } ) { |names| [names, TASKS[0], compare( names, TASKS[0] )] }
singles.each { |names, tasks, (found, *)| known << [names, tasks, found] unless found.empty? }
tick.( "#{singles.size} projects of one feature or none, #{known.size} differ" )

random   = Random.new( SEED )
projects = Array.new( COUNT ) do
  names = ATOMS.keys.sample( random.rand( 2..7 ), random: random )
  names = names.uniq { |name| ATOMS[name][:slot]&.first( 2 ) || name }
  [names, TASKS.sample( random: random )]
end
results = Trial.each_parallel( projects ) do |names, tasks|
  found, before, after = compare( names, tasks )
  [names, tasks, found, before.map { |b| b[:code] }, after.map { |a| a[:code] }]
end
tick.( "#{COUNT} random projects, #{results.count { |r| r[2].any? }} differ" )

# Every loss, and the features of the projects it is seen in: the risk that matters most
losses = Hash.new { |hash, key| hash[key] = [] }
results.each { |names, tasks, found| found.each { |i| losses[[i[0].sub( /run (\d) (?:test|release)/, 'run \1' ), File.basename( i[2] )]] << names if %w[lost exit].include?( i[1] ) } }
puts "Losses, each with the features every project that has it shares, or the commonest three"
losses.sort_by { |key, lists| [-lists.size, key.join] }.each do |(where, what), lists|
  shared = lists.reduce( :& )
  common = lists.flatten.tally.max_by( 3 ) { |_, n| n }.map { |name, n| "#{name} (#{n})" }
  puts "  #{lists.size}x #{where}: #{what} <- #{shared.empty? ? "commonest #{common.join( ', ' )}" : shared.join( ', ' )}"
end
puts

explained = ->(names, found) do
  shapes = known.select { |atoms, _| (atoms - names).empty? }.flat_map { |_, _, items| items.map { |i| shape( i ) } }.to_set
  found.reject { |item| shapes.include?( shape( item ) ) }
end

# What no feature alone explains is shrunk: a feature is dropped for as long as something
# unexplained remains. The smallest projects first, since one often explains many.
limit = Integer( ENV['SHRINK'] || 40 )
loop do
  names, tasks, found = results.select { |r| explained.( r[0], r[2] ).any? }.min_by { |r| [r[0].size, r[2].size] }
  break if names.nil? || (limit -= 1).negative?

  loop do
    candidates = names.map { |name| [names - [name], tasks] } + (tasks == TASKS[0] ? [] : [[names, TASKS[0]]])
    tried = Trial.each_parallel( candidates ) { |fewer, with| [fewer, with, compare( fewer, with ).first] }
    less  = tried.find { |fewer, _, again| explained.( fewer, again ).any? }
    break if less.nil?

    names, tasks, found = less
  end
  known << [names, tasks, found]
  tick.( "shrunk to #{names.join( ' + ' )} [#{tasks}], #{results.count { |r| explained.( r[0], r[2] ).any? }} left" )
end

puts "#{COUNT} random projects and #{singles.size} of one feature or none, seed #{SEED}, #{(Time.now - start).round} s"
puts "Same in everything: #{results.count { |r| r[2].empty? }} random, #{singles.count { |s| s[2][0].empty? }} single"
puts "Exit codes of the two runs before and after, random: #{results.map { |r| [r[3], r[4]] }.tally}"
puts "Random projects with a difference no smaller project explains: #{results.count { |names, _, found| explained.( names, found ).any? }}"
puts
known.sort_by { |names, tasks, _| [names.size, tasks == TASKS[0] ? 0 : 1, names.join] }.each do |names, tasks, items|
  hits = results.count { |r| (names - r[0]).empty? && (r[2].map { |i| shape( i ) } & items.map { |i| shape( i ) }).any? }
  puts "## #{names.empty? ? '(the plain project)' : names.join( ' + ' )}   [#{tasks}]   seen in #{hits} random projects"
  items.group_by { |i| i[0..1] }.each { |(where, kind), list| puts "  #{where} #{kind}: #{list.map( &:last ).join( ', ' )[0, 330]}" }
end
