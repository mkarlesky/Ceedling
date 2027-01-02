# ruby explain.rb <files>: each project that differs, by the line of the plan that explains it
require 'json'
MISSING = /does not exist in the filesystem|yielded no|failed validation|names no|name nothing|names nothing/
EARLY   = /leaves out nothing/
# Read by hand
BY_HAND = { 1131 => 'Each build lists after its own hook: the release runs ahead of the hook that writes the file', 1190 => 'A plugin that appends in setup, beside a hook: the order on the first run (the report)', 1315 => 'A plugin that appends in setup, beside a hook: the order on the first run (the report)',
            1290 => 'Row 4: a single-file task for a file that a hook writes', 1297 => 'Row 4: a single-file task for a file that a hook writes', 1313 => 'Row 4: a single-file task for a file that a hook writes' }.freeze
def texts(x) = [x].flatten.flat_map { |d| d ? [d['gone'], d['new']].flatten.compact : [] }
# The plan's line for how one version differs, or nil
def why(r, version)
  runs  = r[version]
  return :same if runs.nil?
  clean = r["#{version} clean2"]
  return :same if runs.all?( &:empty? )
  said  = runs.map { |d| d['messages'] }
  only  = runs.flat_map( &:keys ).uniq == ['messages']
  return "'-:' entries warn at the point, and in a listing task" if only && texts( said ).all? { |t| t.match?( EARLY ) }
  return 'Entries that name nothing: looked at after the hooks' if said.compact.flat_map { |d| d['gone'] }.any? { |t| t.match?( MISSING ) }
  hooked = r['tags'].include?( 'hook' )
  return "Today, and after: the first run gives what today's second clean run gives" if hooked && clean && clean.empty?
  made = r['tasks'].join( ' ' )[/module:(create|destroy)/]
  return "Each build makes its own set: module:create ahead of a build in one command#{', beside a hook' if hooked}" if made
  return BY_HAND[r['seed']]
end
rows = ARGV.flat_map { |f| File.readlines( f ).map { |l| JSON.parse( l ) } }
puts "#{rows.size} projects, #{rows.sum { |r| r['tasks'].size }} commands, #{rows.count { |r| r['codes']['before'].first.zero? }} exit 0 on the first run before P1"
%w[P1a P1b].each do |v|
  puts "#{v}:"
  rows.group_by { |r| why( r, v ) }.sort_by { |_, l| -l.size }.each do |reason, list|
    codes = list.map { |r| "#{r['codes']['before'].first}→#{r['codes'][v].first}" }.tally
    puts "  #{list.size} #{reason || 'NOT EXPLAINED'} (exit code of run 1: #{codes.map { |c, n| "#{c} ×#{n}" }.join( ', ' )})#{"  seeds #{list.map { |r| r['seed'] }.join( ',' )}" unless reason == :same}"
  end
end
rows.each { |r| %w[P1a P1b].each { |v| puts "  exit 0 → 1: seed #{r['seed']} #{v} #{r['tasks'].inspect}" if r['codes'][v].first > r['codes']['before'].first } }
