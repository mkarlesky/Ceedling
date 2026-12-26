# Compares each project's builds on `master` with those on one other checkout, from a run's results.json.
#   ruby trial/compare.rb OUTDIR/results.json [--all]
# STOPS: a build passes on master and not on the other. WRONG: both pass, and an object linked or a header an object
# read differs. FIXED: the other passes where master fails. Without --all, only STOPS and WRONG are listed in full.
require 'json'
rows  = JSON.parse(File.read(ARGV[0], encoding: 'UTF-8'))
other = (rows.map { |r| r['checkout'] }.uniq - ['master']).first or abort 'one checkout besides master is needed'
tally = Hash.new(0)
rows.group_by { |r| r.values_at('name', 'order', 'cc', 'std') }.each do |key, set|
  m, p = ['master', other].map { |c| set.find { |r| r['checkout'] == c }['builds'] }
  ok   = ->(b) { b['exit'].zero? && b['tests'] =~ %r{\A(\d+)/\1\z} }
  show = ->(bs) { bs.map { |b| ok.(b) ? "ok#{b['tests'][/\d+/]}" : 'FAIL' }.join(',') }
  diff = m.zip(p).each_with_index.flat_map { |(a, b), n|
    next [] unless ok.(a) && ok.(b)
    out = []
    out << "b#{n + 1} tests #{a['tests']} -> #{b['tests']}" if a['tests'] != b['tests']
    out << "b#{n + 1} objects +#{(b['objects'] - a['objects']).inspect} -#{(a['objects'] - b['objects']).inspect}" if a['objects'] != b['objects']
    (a['reads'].keys | b['reads'].keys).each { |o| x, y = a['reads'][o] || [], b['reads'][o] || []; out << "b#{n + 1} #{File.basename(o)} reads +#{(y - x).inspect} -#{(x - y).inspect}" if x != y }
    out }
  notes = m.zip(p).flat_map { |a, b| b['notes'] - a['notes'] }.uniq
  tag  = if m.zip(p).any? { |a, b| ok.(a) && !ok.(b) } then 'STOPS' elsif diff.any? then 'WRONG' elsif m.zip(p).any? { |a, b| !ok.(a) && ok.(b) } then 'FIXED' else 'same' end
  tally[tag] += 1
  next unless ARGV.include?('--all') || %w[STOPS WRONG].include?(tag)
  text = tag == 'STOPS' ? p.flat_map { |b| b['errors'] }.first.to_s.gsub(%r{\S*/(?=ceedling_partial)}, '')[0, 160] : (diff + notes.map { |n| "note: #{n}" }).first(3).join(' | ')[0, 400]
  puts format('%-6s %-30s %-20s %-6s %-7s %-14s %-14s %s', tag, *key, show.(m), show.(p), text)
end
p tally
