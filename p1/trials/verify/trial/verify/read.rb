# Groups the differences gen.rb wrote: ruby read.rb <files>
require 'json'
rows = ARGV.flat_map { |f| File.readlines( f ).map { |l| JSON.parse( l ) } }.sort_by { |r| r['seed'] }
ok = rows.count { |r| r['codes']['before'].first.zero? }
puts "#{rows.length} projects, #{ok} exit 0 on the first run before P1"
%w[P1a P1b].each do |v|
  next unless rows.first.key?( v )
  same = rows.select { |r| r[v].all?( &:empty? ) }
  puts "#{v}: #{same.length} the same in both runs, #{rows.length - same.length} differ"
  (rows - same).each do |r|
    puts "  seed #{r['seed']} #{r['tags'].uniq.join( ',' )} | #{r['tasks'].join( ' ' )} | before #{r['codes']['before'].inspect} #{v} #{r['codes'][v].inspect} | run 1 #{r[v][0].keys.join( ',' )} run 2 #{r[v][1].keys.join( ',' )}#{" | against clean2: #{r["#{v} clean2"].keys.join( ',' ).then { |k| k.empty? ? 'SAME' : k }}" if r.key?( "#{v} clean2" )}"
  end
end
