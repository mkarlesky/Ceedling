# ruby -I<tree>/lib cost.rb <dir>   PathList of 10,000 files on disk, built twice, and 50,000 marker intakes
require 'benchmark'; require 'fileutils'; require 'ceedling/constants'; require 'ceedling/paths/path_list'
Dir.chdir( ARGV[0] )
200.times { |d| FileUtils.mkdir_p( "s/d#{d}" ); 50.times { |f| FileUtils.touch( "s/d#{d}/f#{f}.c" ) } } unless Dir.exist?( 's' )
files = Dir['s/**/*.c']
ms = ->(&b) { (Array.new( 3 ) { Benchmark.realtime( &b ) }.min * 1000).round( 1 ) }
first = (Benchmark.realtime { PathList.new( files ) } * 1000).round( 1 )
puts "list of #{files.size}, first #{first} ms, again #{ms.call { PathList.new( files ) }} ms"
if defined?( PathRef ) && PathRef.respond_to?( :intake )
  puts "50,000 marker intakes #{ms.call { 50_000.times { |i| PathRef.of( files[i % 500], source: :marker ).absolute } }} ms, with a .. each #{ms.call { 50_000.times { |i| PathRef.of( "s/d1/../#{files[i % 500]}", source: :marker ).absolute } }} ms"
end
