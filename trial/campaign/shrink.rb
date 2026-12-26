# Shrinks a project of the campaign, dropping settings, files and lines for as long as both builds still end as they did.
#
#   ruby shrink.rb --master DIR --branch DIR [--cc gcc13] [--work DIR] [--seconds N] -o OUT.yml FOUND.yml
#
# What must stay: whether each checkout builds and passes, the objects one has and the other lacks, which generated
# file took the second form, the values a failed assertion saw, and the kind of the first error.
# It cuts text and knows no C, so read what it leaves: a line it dropped can have been what made the project valid.
require_relative 'run'

opts = { cc: 'gcc13', seconds: 60, work: Dir.mktmpdir('shrink') }
OptionParser.new do |o|
  o.on('--master X') { |v| opts[:master] = File.expand_path(v) }
  o.on('--branch X') { |v| opts[:branch] = File.expand_path(v) }
  o.on('--cc X') { |v| opts[:cc] = v }
  o.on('--work X') { |v| opts[:work] = File.expand_path(v) }
  o.on('--seconds N', Integer) { |v| opts[:seconds] = v }
  o.on('-o X') { |v| opts[:out] = v }
end.parse!

found = YAML.load_file(ARGV.fetch(0), permitted_classes: [Symbol])
bench = Campaign::Bench.new(opts[:work], { 'master' => opts[:master], 'branch' => opts[:branch] }, ENV.fetch('TRIAL_SHIMS'), opts[:cc])
builds = 0
ending = lambda do |tree, settings|
  m, b = %w[master branch].map { |l| builds += 1; bench.build(tree, settings, l) }
  names = [m, b].map { |r| r[:objects].keys }
  apart = m[:ok] && b[:ok] ? [names[0] - names[1], names[1] - names[0]] : []
  [m, b].map { |r| [r[:ok], r[:ok] ? nil : Campaign.why(r[:out]).first, r[:out].scan(/Expected -?\d+ Was -?\d+/).uniq] } +
    [apart, b[:second].select { |o| b[:objects].key?(o) }.reject { |o| o.include?('_runner') }]
end

tree, settings = found['tree'], found['project']
goal = ending.(tree, settings)
limit = Time.now + opts[:seconds]
keep = ->(t, s) { Time.now < limit && ending.(t, s) == goal }

settings.each_key do |section|
  less = settings.reject { |k, _| k == section }
  next settings = less if keep.(tree, less)
  next unless settings[section].is_a?(Hash)
  settings[section].each_key { |k| less = settings.merge(section => settings[section].reject { |j, _| j == k }); settings = less if keep.(tree, less) }
end
loop do
  before = tree
  tree.each_key { |f| less = tree.reject { |k, _| k == f }; tree = less if f !~ %r{\Atest/test_} && keep.(less, settings) }
  tree.each_key do |f|
    size = [tree[f].lines.size / 2, 1].max
    while size >= 1
      at = 0
      while at < tree[f].lines.size && Time.now < limit
        lines = tree[f].lines
        less = tree.merge(f => (lines[0...at] + (lines[at + size..] || [])).join)
        keep.(less, settings) ? tree = less : at += size
      end
      size /= 2
    end
  end
  break if tree == before || Time.now >= limit
end
File.write(opts[:out], YAML.dump({ 'note' => "shrunk from #{File.basename(ARGV[0])}", 'project' => settings, 'tree' => tree }))
puts "#{builds} builds, #{found['tree'].values.sum { |t| t.lines.size }} lines to #{tree.values.sum { |t| t.lines.size }}, #{Time.now >= limit ? 'stopped by the clock' : 'nothing more to cut'}", "ends as: #{goal.inspect}"
