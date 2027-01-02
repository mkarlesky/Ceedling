# equality.rb <prototype tree>   Step 13: which way of writing a spec sees a changed spelling. Each fault is planted in PathRef, one at a time.
$LOAD_PATH.unshift "#{ARGV[0]}/lib"; require 'tmpdir'; require 'fileutils'; require 'rspec/expectations'; require 'rspec/matchers'; require 'ceedling/constants'; require 'ceedling/paths/path_list'; require 'ceedling/paths/path_ref'
include RSpec::Matchers
PathRef.mode = (ENV['PATHREF_KEY'] || 'file').to_sym
ok = ->(&b) { begin; b.call; 'passes'; rescue RSpec::Expectations::ExpectationNotMetError then '**fails**' end }
FAULTS = {
  'none' => [:x, nil],
  '`relative` gives the absolute path' => [:relative, -> { absolute }],
  '`relative` keeps the text as written' => [:relative, -> { written }],
  '`relative` follows the link' => [:relative, -> { ProjectPaths.relative(real) }],
  '`to_s` gives the key, folded' => [:to_s, -> { key.downcase }],
  '`written` is the text after intake' => [:written, -> { text }],
}
ASKS = {
  '`expect( ref ).to eq( PathRef.of( "lnk/A.c" ) )`' => ->(r) { expect(r).to eq(PathRef.of('lnk/A.c')) },
  '`expect( [ref] ).to match_array( [other] )`' => ->(r) { expect([r]).to match_array([PathRef.of('real/A.c')]) },
  '`expect( list ).to include( ref )`' => ->(r) { expect([PathRef.of('lnk/A.c')]).to RSpec::Matchers::BuiltIn::Include.new(r) },
  '`expect( "#{ref}" ).to eq( "lnk/A.c" )`' => ->(r) { expect("#{r}").to eq('lnk/A.c') },
  '`expect( ref.relative ).to eq( "lnk/A.c" )`' => ->(r) { expect(r.relative).to eq('lnk/A.c') },
  '`have_attributes( written:, relative: )`, strings' => ->(r) { expect(r).to have_attributes(written: 'lnk\\A.c', relative: 'lnk/A.c') },
}
Dir.mktmpdir { |d| Dir.chdir(d) { WorkingDir.forget; FileUtils.mkdir_p('real'); File.write('real/A.c', ''); File.symlink('real', 'lnk')
  puts "| The spec says | #{FAULTS.keys.join(' | ')} |", "|#{' --- |' * (FAULTS.size + 1)}"
  ASKS.each { |name, ask| cells = FAULTS.map { |_, (m, body)| klass = PathRef
    old = klass.instance_method(m) if body; klass.define_method(m, &body) if body; PathRef.reset; PathRef.mode = :file
    r = ok.() { ask.(PathRef.of('lnk\\A.c')) }; klass.define_method(m, old) if body; r }
    puts "| #{name} | #{cells.join(' | ')} |" }
  list = PathList.new(['lnk/A.c']); puts "\n`PathList.new( ['lnk/A.c'] ) == PathList.new( ['real/A.c'] )`: #{list == PathList.new(['real/A.c'])}; `== ['real/A.c']`: #{list == ['real/A.c'] rescue $!.class}; `to_a.map( &:to_s )`: #{list.to_a.map(&:to_s)}"
  puts "`{ PathRef.of('lnk/A.c') => 1 }[PathRef.of('real/A.c')]`: #{{ PathRef.of('lnk/A.c') => 1 }[PathRef.of('real/A.c')].inspect}" } }
