# What collecting later, or more than once, costs in a project of 4,000 sources.
#   BASE=<checkout> ruby trial/cost.rb
# CPU seconds of the command, children included, best of 3
require_relative 'project'
require 'benchmark'

files = Trial.mod( 'a' ).merge( Trial.main( 'a' ) )
4000.times { |i| files["src/d#{i % 400}/f#{i}.c"] = "int f#{i}(void) { return 1; }\n" }
2000.times { |i| files["src/d#{i % 400}/f#{i}.h"] = "int f#{i}(void);\n" }
1000.times { |i| files["test/t#{i % 100}/test_f#{i}.c"] = "#include \"unity.h\"\n" }
drop   = "@ceedling[:configurator].redefine_element( :collection_all_tests, COLLECTION_ALL_TESTS.reject { |p| p.match?( /f999/ ) } )"
plugin = ->(body) { files.merge( 'plugins/mine/lib/mine.rb' => "require 'ceedling/plugins/plugin'\nclass Mine < Plugin\n#{body}\nend\n" ) }
mine   = { plugins: { load_paths: ['plugins'], enabled: ['mine'] } }
{ 'no plugin'                                  => [files, {}, [%w[clean], %w[files:source], %w[test:a], ['test:pattern[zz]']]],
  'a plugin reads in setup'                    => [plugin.( 'def setup = COLLECTION_ALL_SOURCE.size' ), mine, [%w[clean], %w[test:a]]],
  'a plugin redefines in setup'                => [plugin.( "def setup = #{drop}" ), mine, [%w[clean], %w[test:a]]],
  'a plugin redefines in setup, reads in three hooks' => [plugin.( "def setup = #{drop}\ndef pre_build(_t) = COLLECTION_ALL_SOURCE.size\ndef pre_test_build(_c, _t) = COLLECTION_ALL_SOURCE.size" ), mine, [%w[test:a]]] }.each do |name, (all, config, tasks)|
  Dir.mktmpdir do |dir|
    Trial.write( dir, all, config )
    tasks.each do |line|
      times = Trial.versions.transform_values { |ced| Array.new( 3 ) { t = Benchmark.measure { Trial.run( ced, dir, *line ) }; t.cutime + t.cstime }.min.round( 2 ) }
      puts "#{name} | #{line.join( ' ' )} | #{times['before']} | #{times['after']}"
    end
  end
end
