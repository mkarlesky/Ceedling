# summary.rb <out dir>...   One row for each project and run output
dirs = ARGV
projects = Dir["#{dirs.first}/*.txt"].map { |f| File.basename(f, '.txt') }.sort
puts "| Project | Version | Tests | Sources | Headers | Passed/failed | test exits | release exits | Objects | Compiled in run 2 |", "|#{' --- |' * 10}"
projects.each do |p|
  dirs.each do |d|
    t = File.read("#{d}/#{p}.txt"); log = ->(k, n) { File.read("#{d}/#{p}.#{k}.#{n}.log") rescue '' }
    lists = %w[Test Source Header].map { |k| t[/#{k} files:\n((?: •.*\n)*)/, 1].to_s.lines.size }
    exits = ->(k) { t.scan(/== #{k}, run \d\nexit (\d+)/).flatten.join(',') }
    res = log.('test:all', 1).scan(/:(PASS|FAIL)\b/).flatten.tally
    objs = t[/== objects\n(.*)/m, 1].to_s.lines.grep(/\.o$/).size
    redo2 = %w[test:all release].sum { |k| log.(k, 2).scan(/^(?:Compiling|Linking|Mocking|Generating)/).size }
    puts "| #{p} | #{File.basename d} | #{lists.join(' | ')} | #{res['PASS'].to_i}/#{res['FAIL'].to_i} | #{exits.('test:all')} | #{exits.('release')} | #{objs} | #{redo2} |"
  end
end
