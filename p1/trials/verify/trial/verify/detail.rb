# ruby detail.rb <seed,seed> <files>: what differs, in full
require 'json'
seeds = ARGV.shift.split( ',' ).map( &:to_i )
ARGV.flat_map { |f| File.readlines( f ).map { |l| JSON.parse( l ) } }.select { |r| seeds.include?( r['seed'] ) }.each do |r|
  puts "### #{r['seed']} #{r['tasks'].join( ' ' )} #{r['tags'].uniq.inspect} #{r['codes'].inspect}"
  %w[P1a P1b].each { |v| next unless r[v]; r[v].each_with_index { |d, i| d.each { |k, x| puts "  #{v} run #{i + 1} #{k}:", *(x.is_a?( Hash ) ? x.flat_map { |w, l| l.map { |e| "      #{w}: #{e.to_s[0, 420]}" } } : [x.inspect]) } }
    (r["#{v} clean2"] || {}).each { |k, x| puts "  #{v} clean2 #{k}: #{x.inspect[0, 1200]}" } }
end
