# How long a list takes where each file has a second name
require 'benchmark'; require 'fileutils'; require 'ceedling/paths/path_list'
Dir.chdir( ARGV[0] ); [1000, 2000, 4000].each do |n|
  FileUtils.mkdir_p( ["d#{n}/a", "d#{n}/b"] ); n.times { |i| File.write( "d#{n}/a/f#{i}.c", '' ); File.symlink( "../a/f#{i}.c", "d#{n}/b/f#{i}.c" ) }
  files = %w[a b].flat_map { |d| (0...n).map { |i| "d#{n}/#{d}/f#{i}.c" } }; PathList.new( files )
  puts format( '%d files and as many links: %.2f s, without links %.2f s, a dup.adopt %.2f s', n, Benchmark.realtime { PathList.new( files ) }, Benchmark.realtime { PathList.new( files.first( n ) ) }, Benchmark.realtime { PathList.new( files ).select { true } } )
end
