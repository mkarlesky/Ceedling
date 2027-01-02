# trial/fold_table.rb <ceedling tree> <linux|mac|windows>
# Step 2 by the stubbed table: no folding disk needed. `mac` and `windows` fold everywhere. The version before P1 folds on Windows alone.
tree, os = ARGV; ENV['PATHREF_FOLD'] = 'all' unless os == 'linux'
require 'tmpdir'; require 'fileutils'; $LOAD_PATH.unshift "#{File.expand_path(tree)}/lib"
%w[ceedling/paths/path_list ceedling/paths/collection_index ceedling/paths/matchinator].each { |f| require f }
if os == 'windows' && !defined?(PathRef) then def PathSpellings.key(p) = p.downcase; Matchinator.send(:remove_const, :KEY); Matchinator::KEY = PathSpellings.method(:key) end
d = File.realpath(Dir.mktmpdir); Dir.chdir(d); WorkingDir.remember(d); FileUtils.mkdir_p('src'); %w[Foo.h foo.h].each { |f| File.write("src/#{f}", '') }
one = ->(a, b) { PathList.new([a, b]).size == 1 ? 'one' : 'two' }
i = CollectionIndex.new(PathList.new(%w[src/foo.h test/test_uart.c]))
r = { 'src/Foo.h, src/foo.h' => one.('src/Foo.h', 'src/foo.h'), 'src/a.c, SRC/a.c' => one.('src/a.c', 'SRC/a.c'), 'src/É.h, src/é.h' => one.('src/É.h', 'src/é.h'), 'Straße.h, STRASSE.h' => one.('Straße.h', 'STRASSE.h'), 'ı.h, I.h' => one.('ı.h', 'I.h'),
      'İ.h, i.h' => one.('İ.h', 'i.h'), 'K.h (U+212A), k.h' => one.("\u212A.h", 'k.h'), 'ς.h, σ.h' => one.('ς.h', 'σ.h'), 'é.h composed, é.h decomposed' => one.("\u00e9.h", "e\u0301.h"),
      '[src/a.c] - [src/A.c]' => "#{(PathList.new(['src/a.c']) - ['src/A.c']).size} left", 'contains?( SRC, src/a.c )' => Matchinator.contains?('SRC', 'src/a.c'), 'exact( src/FOO.h )' => i.exact('src/FOO.h').inspect, 'trailing( Foo.h )' => i.trailing('Foo.h').inspect, 'trailing( Test_Uart.c )' => i.trailing('Test_Uart.c').inspect }
r.each { |k, v| puts "#{k}|#{v}" }
