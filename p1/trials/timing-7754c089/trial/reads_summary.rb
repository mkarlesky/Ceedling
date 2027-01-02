# Groups the reads trial/reads_matrix.rb recorded. Prints each site that reads a collection before
# the hooks of its build have fired, then each site that reads one at any time.
rows = File.readlines( ARGV.fetch( 0 ), chomp: true ).map { |line| line.split( "\t", 7 ) }
late = ->( phase, done ) { done.include?( 'pre_test_build' ) && phase.match?( /pipeline (?!pipeline)|task body|hook/ ) || done.include?( 'pre_release_build' ) }
show = lambda do |title, list|
  puts "## #{title}", '| Reads | Phase | Collection, and how | Done by then | Site | Seen with |', '| --- | --- | --- | --- | --- | --- |'
  list.group_by { |_l, _t, how, key, phase, done, site| [phase.sub( /(task body|rule proc) .*/, '\1' ), key.downcase, how, done, site] }.sort_by( &:first ).each do |(phase, key, how, done, site), reads|
    tasks = reads.map { |r| "#{r[0]}: #{r[1]}" }.uniq
    puts "| #{reads.size} | #{phase} | `#{key}` #{how} | #{done.empty? ? 'nothing' : done} | `#{site}` | #{tasks.first( 3 ).join( '; ' )}#{tasks.size > 3 ? " and #{tasks.size - 3} more" : ''} |"
  end
end
show.call( 'Before the hooks of a build', rows.reject { |r| late.call( r[4], r[5] ) } )
puts
puts '## Every site', rows.map { |r| "#{r[6]}  #{r[3].downcase}" }.uniq.sort
