# Sums up runs of run.rb.  ruby trial/campaign/tally.rb OUT/results.jsonl ...
require 'json'
rows = ARGV.flat_map { |f| File.readlines(f).map { |l| JSON.parse(l) } }.uniq { |r| r.values_at('seed', 'index', 'cc') }
puts "projects #{rows.size}, seeds #{rows.map { |r| [r['seed'], r['cc']] }.uniq.sort.map { |s, c| "#{s} (#{c})" }.join(' ')}"
rows.group_by { |r| r['cc'] }.each { |cc, set| puts format('%-6s %s', cc, set.map { |r| r['class'] }.tally.sort.to_h) }
puts "all    #{rows.map { |r| r['class'] }.tally.sort.to_h}"
ok = rows.select { |r| r['master'] == 'ok' }
puts "build on master #{ok.size}, of them on the branch #{ok.count { |r| r['branch'] == 'ok' }}, using the second form #{ok.count { |r| r['used_second'] }}"
bad = rows.reject { |r| r['master'] == 'ok' || r['master'].nil? }
puts "master fails #{bad.size}: #{bad.map { |r| r['master'][0] }.tally}"
types = bad.select { |r| %w[twice left_out].include?(r['master'][0]) }
puts "  by a type defined twice or a header left out #{types.size} (#{(100.0 * types.size / rows.size).round(1)}% of all): #{types.map { |r| r['class'] }.tally}"
puts "projects whose build tried the second form #{rows.count { |r| r['second']&.any? }}, and an object holds it in #{rows.count { |r| r['used_second'] }}"
built = rows.select { |r| r['master'] != 'ok' && (r['branch'] == 'ok' || r['class'] == 'WRONG_VALUE') }
puts "master fails and the branch builds #{built.size}: #{built.map { |r| r['class'] }.tally}, traced #{built.count { |r| r['trace'] }}, values asserted #{built.sum { |r| r['traced'].to_i }}"
puts "traced in all #{rows.count { |r| r['trace'] }}, with a fault #{rows.count { |r| r['trace']&.any? }}"
puts "an excluded copy was read #{rows.count { |r| r['decoy'] }}, not run #{rows.count { |r| r['class'] == 'not_run' }}"
puts 'needs a look:'
rows.select { |r| %w[STOPS DIFFERS WRONG_VALUE not_run].include?(r['class']) || r['trace']&.any? || r['decoy'] }.each do |r|
  puts "  #{r['seed']}/#{r['index']} #{r['class']} as_master=#{r['widths_as_master'].inspect} master=#{Array(r['master']).first} second=#{r['second']&.map { |x| File.basename(x) }} seen=#{r['seen']&.first(2)} #{r['diff']&.first(2)} #{r['trace']&.map { |t| t[0, 150] }&.grep_v(/ not \[/)&.first(2)} #{r['error']}"
end
puts 'traits (projects / of them on master):'
puts rows.flat_map { |r| r['traits'] || [] }.tally.sort_by { |k, v| -v }.map { |k, v| "#{k} #{v}/#{ok.count { |r| r['traits'].include?(k) }}" }.join(', ')
