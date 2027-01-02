# Random trees of links on a case-keeping disk. Two paths have one key exactly where the kernel opens one file by both.
# Run as: ruby -I <tree>/lib 29_key_fuzz.rb <empty dir> <trees> [plant]
require 'fileutils'; require 'ceedling/paths/path_list'
root = File.realpath( ARGV[0] ); trees = ARGV[1].to_i; plant = ARGV[2]; bad = pairs = one = 0
trees.times do |n|
  rng = Random.new( n ); top = "#{root}/t#{n}"; FileUtils.mkdir_p( top ); Dir.chdir( top ); WorkingDir.forget; PathRef.respond_to?( :forget ) ? PathRef.forget : PathRef.reset
  dirs = ['.']; 5.times { |i| d = "#{dirs.sample( random: rng )}/#{%w[a A b].sample( random: rng )}#{i % 2}"; (Dir.mkdir( d ); dirs << d) rescue nil }
  files = []; 5.times { |i| f = "#{dirs.sample( random: rng )}/#{%w[x X y].sample( random: rng )}.c"; files << f; File.write( f, i.to_s ) unless File.exist?( f ) }
  names = files.dup
  7.times do |i|
    at = dirs.sample( random: rng ); to = (rng.rand( 3 ).zero? ? dirs : names).sample( random: rng )
    target = rng.rand( 2 ).zero? ? File.expand_path( to ) : Pathname.new( File.expand_path( to ) ).relative_path_from( File.expand_path( at ) ).to_s rescue next
    link = "#{at}/#{%w[x X l L].sample( random: rng )}#{i}#{'.c' if File.file?( to )}"
    next if (File.symlink( target, link ) || 1) && !File.exist?( link ) rescue next
    File.directory?( link ) ? dirs << link : names << link
  end
  paths = names + dirs.flat_map { |d| files.map { |f| "#{d}/#{File.basename( f )}" } + dirs.map { |e| "#{d}/../#{File.basename( e )}/#{File.basename( files.sample( random: rng ) )}" } }
  paths = paths.select { |f| File.file?( f ) }.uniq.first( 40 )
  keys  = paths.to_h { |f| [f, ListedPath.key( f )] }; keys[paths[0]] = 'planted' if plant
  paths.combination( 2 ) { |a, b| pairs += 1; same = File.identical?( a, b ); one += 1 if same; (bad += 1; puts "#{top}: #{a} #{b} identical=#{same}" if bad < 5) if same != (keys[a] == keys[b]) }
end
puts "#{trees} trees, #{pairs} pairs, #{one} of them one file, #{bad} wrong"
