# Compares the output of every run of reads_matrix.rb on two versions.
#   ruby trial/matrix_diff.rb <out before> <out after>
Encoding.default_external = 'UTF-8'
require_relative 'project'
before, after = ARGV
clean = ->(path) { Trial.stable( File.read( path ).scrub ).gsub( %r{/\S*/(?:base|snap\d+|Ceedling)(?=[/"'\s]|$)}, '$C' ).gsub( %r{/\S*?/[\w\[\]-]+__[\w-]+}, '$P' ).gsub( /duration='\d+'/, "duration='N'" ).lines.map( &:strip ).reject { |l| l.empty? || l.include?( 'CEEDLING_P1' ) } }
names = Dir.children( before ).grep( /\.out$/ ).sort
differ = names.filter_map do |name|
  b, a = clean.( File.join( before, name ) ), clean.( File.join( after, name ) )
  # Parallel steps log in any order
  [name, b - a, a - b] unless b.sort == a.sort
end
puts "#{names.size} runs, #{differ.size} differ"
differ.group_by { |_, gone, new| [gone.first( 4 ), new.first( 4 )] }.sort_by { |_, list| -list.size }.each do |(gone, new), list|
  puts "#{list.size}x #{list.first( 3 ).map( &:first ).join( ', ' )}", gone.map { |l| "  - #{l[0, 200]}" }, new.map { |l| "  + #{l[0, 200]}" }
end
