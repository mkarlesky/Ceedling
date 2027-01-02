# Steps 7 and 8. Each kind of missing entry, and what a build with one goes on to do.
#   BASE=<checkout> ruby trial/missing_entries.rb [kinds|harm]
require_relative 'project'

FILES = Trial.mod( 'a' ).merge( Trial.mod( 'b' ), Trial.main( 'a', 'b' ) ).merge( 'support/help.c' => "int help(void) { return 0; }\n", 'sup/supp.xml' => "<suppressions></suppressions>\n" ).freeze
SAYS  = /WARNING|ERROR|EXCEPTION|NOTICE|🧨|Tested|TESTED|PASSED|FAILED|IGNORED|No tests|undefined|fatal|#\d/

def each_version(files, config, *runs)
  Trial.versions.to_h do |version, ced|
    Dir.mktmpdir do |dir|
      dir = File.realpath( dir )
      Trial.write( dir, files, config )
      [version, runs.map { |tasks| out, code = Trial.run( ced, dir, *tasks ); [tasks.join( ' ' ), code, Trial.stable( out.gsub( dir, '$P' ) )] }]
    end
  end
end

def kinds
  list = []
  %w[test source support include libraries test_toolchain_include release_toolchain_include].each do |key|
    { 'plain' => 'nope', 'missing base' => 'nope/**', 'matches nothing' => 'src/zz*', 'takes out nothing' => '-:nope', 'a file' => 'src/a.c' }
      .each { |kind, entry| list << [":paths #{key}", kind, entry, { paths: { key.to_sym => (Trial::CONFIG[:paths][key.to_sym] || []) + [entry] } }] }
  end
  %w[test source support include assembly].each do |key|
    { 'plain' => 'src/nope.c', 'glob' => 'src/zz*.c', 'takes out nothing' => '-:src/nope.c', 'glob takes out nothing' => '-:src/zz*.c', 'a directory' => 'src' }
      .each { |kind, entry| list << [":files #{key}", kind, entry, { files: { key.to_sym => [entry] } }] }
  end
  list << [':paths cppcheck', "plugin's own", 'nope', { paths: { cppcheck: ['nope'] }, plugins: { enabled: ['cppcheck'] }, cppcheck: { reports: ['text'] } }]
  list << [':files cppcheck', "plugin's own", 'sup/nope.xml', { files: { cppcheck: ['sup/nope.xml'] }, plugins: { enabled: ['cppcheck'] }, cppcheck: { reports: ['text'] } }]
  list << [':cmock unity_helper_path', 'unchanged', 'nope.h', { cmock: { unity_helper_path: ['nope.h'] } }]
  list << [':plugins load_paths', 'unchanged', 'nope', { plugins: { load_paths: ['nope'] } }]

  rows = Trial.each_parallel( list ) do |section, kind, entry, config|
    found = each_version( FILES, Trial.merge( { project: { release_build: true } }, config ), %w[test:all release] )
    said  = found.transform_values { |runs| [runs[0][1], runs[0][2].lines.grep( /WARNING|ERROR|EXCEPTION/ ).map( &:strip ).uniq] }
    [section, kind, entry, said]
  end
  puts '| Entry | Kind | Exit before | Exit after | Said before | Said after |', '|---|---|---|---|---|---|'
  rows.each { |section, kind, entry, said| puts "| `#{section}` `#{entry}` | #{kind} | #{said['before'][0]} | #{said['after'][0]} | #{said['before'][1].join( '<br>' )} | #{said['after'][1].join( '<br>' )} |" }
end

TWO = FILES.merge( 'more/test_m.c' => Trial::TEST.call( 'a' ).sub( 'test_a', 'test_m' ).sub( '(1, a())', '(2, a())' ) ).freeze
BAD = { 'src/c.h' => "int c(void);\n", 'lib/c.c' => "#include \"c.h\"\nint c(void) { return 1; }\n", 'test/test_c.c' => Trial::TEST.call( 'c' ) }.freeze
DEP = { dependencies: { deps: [{ name: 'X', paths: { fetch: 'third/x', source: 'third/x/src', build: 'third/x/src', artifact: 'third/x/src' }, fetch: { method: :none },
                                 build: ["ruby -e \"File.write('x.h', 'int x(void);'); File.write('x.c', 'int x(void) { return 1; }'); File.write('skipped.c', 'int skipped(void) { return 1; }')\""],
                                 artifacts: { includes: ['x.h'], source: ['./'] } }] }, plugins: { enabled: ['dependencies'] }, project: { release_build: true } }.freeze

HARM = {
  'the only :test entry misspelled'                 => [FILES, { paths: { test: ['tset/**'] } }, %w[test:all]],
  'the only :test entry misspelled, one test named' => [FILES, { paths: { test: ['tset/**'] } }, %w[test:a]],
  'the only :test entry misspelled, a pattern'      => [FILES, { paths: { test: ['tset/**'] } }, ['test:pattern[a]']],
  'the only :test entry misspelled, a report'       => [FILES, { paths: { test: ['tset/**'] }, plugins: { enabled: %w[report_tests_pretty_stdout report_tests_log_factory] }, report_tests_log_factory: { reports: ['junit'] } }, %w[test:all]],
  'the only :test entry misspelled, gcov'           => [FILES, { paths: { test: ['tset/**'] }, plugins: { enabled: ['gcov'] }, gcov: { reports: ['HtmlBasic'] } }, %w[gcov:all]],
  'the only :test entry misspelled, quiet'          => [FILES, { paths: { test: ['tset/**'] } }, %w[test:all --verbosity=errors]],
  'the only :source entry misspelled'               => [FILES, { paths: { source: ['scr/**'] } }, %w[test:all]],
  'the only :source entry misspelled, release'      => [FILES, { paths: { source: ['scr/**'] }, project: { release_build: true } }, %w[release]],
  'the only :include entry misspelled'              => [FILES, { paths: { include: ['scr/**'] } }, %w[test:all]],
  'one of two :test entries misspelled, and its test would fail' => [TWO, { paths: { test: ['test/**', 'mroe'] } }, %w[test:all]],
  'the same, spelled right'                         => [TWO, { paths: { test: ['test/**', 'more'] } }, %w[test:all]],
  'one of two :source entries misspelled'           => [FILES.merge( BAD ), { paths: { source: ['src/**', 'libb'] } }, %w[test:all]],
  'a :files test misspelled'                        => [TWO, { files: { test: ['more/test_n.c'] } }, %w[test:all]],
  'a test to leave out misspelled'                  => [TWO, { paths: { test: ['test/**', 'more'] }, files: { test: ['-:more/test_n.c'] } }, %w[test:all]],
  'a :libraries entry misspelled'                   => [FILES, { paths: { libraries: ['lbi'] }, libraries: { test: ['none'] } }, %w[test:all]],
  'a :test_toolchain_include entry misspelled'      => [FILES.merge( 'test/test_a.c' => "#include \"tool.h\"\n#{FILES['test/test_a.c']}", 'tool/tool.h' => '' ), { paths: { test_toolchain_include: ['tol'] } }, %w[test:all]],
  'listing only'                                    => [FILES, { paths: { test: ['tset/**'] } }, %w[files:test]],
  'step 8: -: of a file a dependency makes'         => [FILES.merge( 'third/x/src/keep' => '' ), Trial.merge( DEP, files: { source: ['-:third/x/src/skipped.c'] } ), %w[release], %w[release], %w[files:source]],
  'step 8: -: of a file no dependency makes'        => [FILES.merge( 'third/x/src/keep' => '' ), Trial.merge( DEP, files: { source: ['-:third/x/src/skiped.c'] } ), %w[release], %w[release]]
}.freeze

def harm
  done = Trial.each_parallel( HARM.to_a ) { |name, (files, config, *runs)| [name, config, each_version( files, config, *runs )] }
  done.each do |name, config, found|
    puts "## #{name}", "    #{config.to_json}"
    found.each { |version, runs| runs.each { |tasks, code, out| puts "#{version}: ceedling #{tasks} -> exit #{code}", out.lines.reject { |l| l.strip.empty? }.map { |l| "    #{l}" } } }
  end
end

require 'json'
kinds unless ARGV[0] == 'harm'
harm  unless ARGV[0] == 'kinds'
