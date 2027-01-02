# Steps 9 and 10. Tasks that name one file, other tasks a wider rule could catch, and tasks
# that must not build a collection.
#   BASE=<checkout> ruby trial/single_file_tasks.rb
# ALWAYS=1 prints the cases that are the same too.
require_relative 'project'

WRITER = ->(hook, arguments, code) { { 'plugins/mine/lib/mine.rb' => "require 'ceedling/plugins/plugin'\nclass Mine < Plugin\n  def #{hook}(#{arguments}) = #{code}\nend\n" } }
TEST_G = "File.write( 'test/test_g.c', File.read( 'test/test_a.c' ).gsub( 'test_a', 'test_g' ) )"
SRC_G  = "File.write( 'src/g.c', 'int g(void) { return 1; }' )"
MINE   = { plugins: { load_paths: ['plugins'], enabled: ['mine'] } }.freeze
GCOV   = { plugins: { enabled: ['gcov'] }, gcov: { reports: [] } }.freeze
PLAIN  = Trial.mod( 'a' ).merge( Trial.mod( 'b' ), Trial.main( 'a', 'b' ), 'asm/start.s' => ".globl start\nstart:\n ret\n" ).freeze
TIED   = PLAIN.merge( 'test/one/test_t.c' => Trial::TEST.call( 'a' ).sub( 'test_a', 'test_t' ), 'test/two/test_t.c' => Trial::TEST.call( 'a' ).sub( 'test_a', 'test_t' ), 'src/one/t.c' => "int t1(void) { return 1; }\n", 'src/two/t.c' => "int t2(void) { return 1; }\n" ).freeze
RAKE   = ->(text) { { 'plugins/mine/mine.rake' => text, 'plugins/mine/lib/mine.rb' => "require 'ceedling/plugins/plugin'\nclass Mine < Plugin\nend\n" } }
ASM    = { project: { release_build: true }, release_build: { use_assembly: true }, paths: { source: ['src/**', 'asm'] }, extension: { assembly: '.s' } }.freeze
DEP    = { dependencies: { deps: [{ name: 'X', paths: { fetch: 'third/x', source: 'third/x', build: 'third/x', artifact: 'third/x' }, fetch: { method: :none },
                                    build: ["ruby -e \"File.write('x.h', 'int x(void);'); File.write('x.c', 'int x(void) { return 1; }')\""], artifacts: { includes: ['x.h'], source: ['./'] } }] },
           plugins: { enabled: ['dependencies'] }, project: { release_build: true } }.freeze

CASES = {}
%w[a test_a test_a.c test/test_a.c ./test/test_a.c test/a zz test_zz.c A a.c src/a.c a.o t one/t one/test_t.c].each do |name|
  CASES["test:#{name}"] = [TIED, {}, ["test:#{name}"]]
  CASES["gcov:#{name}"] = [TIED, GCOV, ["gcov:#{name}"]]
end
%w[a.c a src/a.c ./src/a.c b.c zz.c t.c one/t.c a.h main.c].each { |name| CASES["release:compile:#{name}"] = [TIED, { project: { release_build: true } }, ["release:compile:#{name}"]] }
%w[start.s start asm/start.s zz.s].each { |name| CASES["release:assemble:#{name}"] = [PLAIN, ASM, ["release:assemble:#{name}"]] }
CASES['release:compile with no release build'] = [PLAIN, {}, %w[release:compile:a.c]]
[['pre_build', '_t'], ['pre_test_build', '_c, _t']].each { |hook, args| CASES["test:g, #{hook} writes it"] = [PLAIN.merge( WRITER.( hook, args, TEST_G ) ), MINE, %w[test:g]] }
[['pre_build', '_t'], ['pre_release_build', '_t']].each { |hook, args| CASES["release:compile:g.c, #{hook} writes it"] = [PLAIN.merge( WRITER.( hook, args, SRC_G ) ), Trial.merge( MINE, project: { release_build: true } ), %w[release:compile:g.c]] }
CASES['release:compile:x.c, a dependency makes it'] = [PLAIN.merge( 'third/x/keep' => '' ), DEP, %w[release:compile:x.c]]
CASES['test:a, pre_test_build makes a second test_a'] = [PLAIN.merge( WRITER.( 'pre_test_build', '_c, _t', "(FileUtils.mkdir_p( 'test/new' ); FileUtils.cp( 'test/test_a.c', 'test/new/test_a.c' ))" ) ), MINE, %w[test:a]]
CASES['test:b, pre_test_build deletes it'] = [PLAIN.merge( WRITER.( 'pre_test_build', '_c, _t', "FileUtils.rm_f( 'test/test_b.c' )" ) ), MINE, %w[test:b]]

[['test:all'], ['test:pattern[a]'], ['test:pattern[zz]'], ['test:path[test]'], ['test:path[zz]'], %w[test:a test:b], %w[test:a test:zz], %w[test:zz test:a], %w[test:a test:a], ['test:'], ['test'], ['test:*'], ['test:delta'], ['tests:a'], ['test:a[b]'],
 ['test:all:x'], ['gen:mocks:all'], ['gen:mocks:a'], ['gen:mocks:zz'], ['gen:test_runner:a'], ['gen:test_runner:zz'], ['gen:preprocess:test:a'], ['release:compile:'], ['release:zz'], ['nothing']].each do |tasks|
  CASES["tasks #{tasks.join( ' ' )}"] = [PLAIN, { project: { release_build: true } }, tasks]
end
CASES["a plugin's own test:mine"]          = [PLAIN.merge( RAKE.( "namespace( :test ) { task( :mine ) { puts 'SEEN mine' } }" ) ), MINE, %w[test:mine]]
CASES["a plugin's own rule for test:x_…"]  = [PLAIN.merge( RAKE.( "rule( /^test:x_\\S+$/ ) { |t| puts \"SEEN \#{t.name}\" }" ) ), MINE, %w[test:x_1]]
CASES["a plugin's task needs test:a"]      = [PLAIN.merge( RAKE.( "task( mine: 'test:a' ) { puts 'SEEN mine' }" ) ), MINE, %w[mine]]
CASES["a plugin's task needs test:zz"]     = [PLAIN.merge( RAKE.( "task( mine: 'test:zz' ) { puts 'SEEN mine' }" ) ), MINE, %w[mine]]
CASES["a plugin's task reads t.source"]    = [PLAIN.merge( RAKE.( "task( :mine ) { puts \"SEEN \#{Rake::Task['test:a'].source.inspect} \#{Rake::Task['test:a'].prerequisites}\" }" ) ), MINE, %w[mine]]
CASES["a plugin asks task_defined? test:zz"] = [PLAIN.merge( RAKE.( "task( :mine ) { puts \"SEEN \#{Rake::Task.task_defined?( 'test:zz' )} \#{(Rake::Task['test:zz'].name rescue $!.message)}\" }" ) ), MINE, %w[mine]]
CASES['a file named test:a']               = [PLAIN.merge( 'test:a' => 'x' ), {}, %w[test:a]]
CASES['cppcheck:a.c and a miss']           = [PLAIN, { plugins: { enabled: ['cppcheck'] }, cppcheck: { reports: ['text'] } }, %w[cppcheck:zz.c]]

# Step 10: a dependency to fetch would show in the output, and the trace names any point
%w[clean clobber version summary environment help].each do |task|
  CASES["reads: #{task}"] = [PLAIN.merge( 'third/x/keep' => '' ), DEP, [task]]
end
CASES['reads: clean, a :paths entry missing'] = [PLAIN, { paths: { source: ['src/**', 'nope'] } }, %w[clean]]
CASES['reads: clobber, a :paths entry missing'] = [PLAIN, { paths: { source: ['src/**', 'nope'] } }, %w[clobber]]
CASES['reads: clean test:a']  = [PLAIN, {}, %w[clean test:a]]
CASES['reads: clobber, roots share a marker'] = [PLAIN, {}, %w[clobber]]

same = []
found = Trial.each_parallel( CASES.to_a ) do |name, (files, config, tasks)|
  outcome = Trial.versions.to_h do |version, ced|
    Dir.mktmpdir do |dir|
      dir = File.realpath( dir )
      Trial.write( dir, files, config )
      out, code = Trial.run( ced, dir, *tasks, env: { 'CEEDLING_P1_TRACE' => File.join( dir, 'points' ), 'READS_LABEL' => 'point' } )
      points = File.exist?( File.join( dir, 'points' ) ) ? File.readlines( File.join( dir, 'points' ), chomp: true ).map { |l| l.split( "\t" ).drop( 1 ).join( ' at ' ) } : []
      [version, [code, Trial.stable( out.gsub( dir, '$P' ) ).lines.map( &:rstrip ).reject { |l| l.empty? || l.match?( /Loaded project|> Using|> Working|set up completed|operations completed/ ) }, points]]
    end
  end
  [name, tasks, outcome]
end
found.each do |name, tasks, outcome|
  b, a = outcome.values_at( 'before', 'after' )
  # Parallel steps log in any order
  if b[0] == a[0] && b[1].sort == a[1].sort
    same << "#{name} (exit #{b[0]}; #{(b[1].grep( /ERROR|EXCEPTION|WARNING|NOTICE/ ).first || 'builds').sub( /\A\s*[^\w]*/, '' )[0, 110]})#{" points: #{a[2].join( ', ' )}" if name.start_with?( 'reads' )}"
    next unless ENV['ALWAYS']
  end
  puts "## #{name}: ceedling #{tasks.join( ' ' )}"
  puts "  before, exit #{b[0]}", (b[1] - a[1]).first( 12 ).map { |l| "    #{l[0, 220]}" }, "  after, exit #{a[0]}", (a[1] - b[1]).first( 12 ).map { |l| "    #{l[0, 220]}" }, "    points: #{a[2].join( ', ' )}"
end
puts '', 'Same output and exit code:', same.map { |line| "- #{line}" }
