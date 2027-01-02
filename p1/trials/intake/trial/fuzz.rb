# fuzz.rb <base tree> <prototype tree> [runs] [seed]   Step 12: which spellings each version calls one file.
# NO_CLIMB=1 leaves out the spellings that hold `..`.
# PLANT=1 changes one answer of the prototype, to see the report find it. Worker mode: fuzz.rb --answer <tree> <runs> <seed>
require 'json'; require 'open3'; require 'tmpdir'; require 'fileutils'
NAMES = ['a', 'A', 'b', 'c d', "\u00e9", "x#1", 'b$', 'q"t', "t\tb", ' s', "\xF1".b].map { |n| n.dup.force_encoding('UTF-8') }
def tree(rng)
  dirs = ['.']
  (2 + rng.rand(4)).times { d = File.join(dirs.sample(random: rng), NAMES.sample(random: rng)); (FileUtils.mkdir_p(d); dirs << d) rescue nil }
  files = (3 + rng.rand(4)).times.map { f = File.join(dirs.sample(random: rng), "#{NAMES.sample(random: rng)}.c"); (File.write(f, f) ; f) rescue nil }.compact
  links = (1 + rng.rand(4)).times.map { at = File.join(dirs.sample(random: rng), "l#{rng.rand(3)}#{['', '.c'].sample(random: rng)}")
    next if File.symlink?(at) || File.exist?(at)
    to = [*dirs, *files, File.join('.', 'gone')].sample(random: rng); File.symlink(File.expand_path(to), at); File.directory?(at) ? dirs << at : files << at; at }.compact
  [dirs.uniq, files.uniq, links]
end
def spell(rng, path, dirs)
  path = path.b
  case ENV['NO_CLIMB'] ? [0, 1, 2, 4, 6, 7].sample(random: rng) : rng.rand(8)
  when 0 then path.delete_prefix('./') when 1 then File.expand_path(path.dup.force_encoding('UTF-8')).b when 2 then path.gsub('/', '//')
  when 3 then "#{dirs.sample(random: rng)}/../".b + path.delete_prefix('./') when 4 then File.dirname(path) + '/./' + File.basename(path)
  when 5 then "#{File.dirname(path)}/#{%w[missing b].sample(random: rng)}/../".b + File.basename(path) when 6 then path.swapcase else path end.force_encoding('UTF-8')
end
if ARGV[0] == '--answer'
  _, root, runs, seed = ARGV; $LOAD_PATH.unshift "#{root}/lib"; require 'ceedling/paths/collection_index'; require 'ceedling/paths/matchinator'
  top = ''; hex = ->(s) { s.b.sub(top.b, '<root>'.b).unpack1('H*') }; safe = ->(&b) { b.call rescue "#{$!.class}" }
  runs.to_i.times do |run|
    rng = Random.new(seed.to_i + run)
    Dir.mktmpdir { |d| d = File.realpath(d); top = d; Dir.chdir(d) { WorkingDir.forget; PathRef.reset if defined?(PathRef)
      dirs, files, = tree(rng)
      paths = Array.new(10) { spell(rng, files.sample(random: rng), dirs) }.uniq
      good = paths.select { |p| PathList.new([p]) rescue nil }
      list = safe.() { PathList.new(good) }; index = safe.() { CollectionIndex.new(list) }
      some = Array.new(3) { dirs.sample(random: rng) }
      kernel = paths.map { |p| r = (File.realpath(p) rescue nil); e = (File.join(File.realpath(File.dirname(p)), File.basename(p)) rescue nil); [r, e && File.symlink?(e) | File.exist?(e.to_s) ? e : nil] }
      truth = { file: kernel.map { |r, _| r && hex.(r) }, entry: kernel.map { |_, e| e && hex.(e) } }
      truth[:below] = some.map { |x| r = File.realpath(x); kernel.map { |_, e| e && (e.b == r.b || e.b.start_with?(r.b + '/'.b)) } }
      puts JSON.generate(run: run, paths: paths.map(&hex), some: some.map(&hex), truth: truth, tree: Dir.glob('**/*').sort.map { |f| hex.(f + (File.symlink?(f) ? " -> #{File.readlink(f).sub("#{d}/", '')}" : File.directory?(f) ? '/' : '')) },
        PathList: paths.map { |p| safe.() { good.index { |q| ListedPath.place(q) == ListedPath.place(p) }&.then { |i| paths.index(good[i]) } || 'refused' } },
        CollectionIndex: paths.map { |p| safe.() { index.exact(p)&.then { |f| paths.index(f.to_s) } } },
        contains: some.map { |x| paths.map { |p| safe.() { Matchinator.contains?(x, p) } } },
        trailing: paths.map { |p| t = Matchinator.segments(File.basename(p).b.swapcase.force_encoding('UTF-8')).join rescue ''; safe.() { index.trailing(t).size } }) } }
  end
  exit
end
base, proto, runs, seed = ARGV; runs = (runs || 400).to_i; seed = (seed || 1).to_i
answers = [[base, 'before'], [proto, 'after']].map { |root, _| Thread.new { o, e, s = Open3.capture3('ruby', __FILE__, '--answer', root, runs.to_s, seed.to_s); abort(e[0, 2000]) unless s.success?; o.lines.map { |l| JSON.parse(l) } } }.map(&:value)
answers[1][5]['PathList'][-1] = 'planted' if ENV['PLANT']
show = ->(h) { [h].pack('H*').inspect[1..-2] }
groups = Hash.new { |h, k| h[k] = [] }; pairs = 0
answers[0].zip(answers[1]).each do |a, b|
  raise "the trees differ in run #{a['run']}" unless a['paths'] == b['paths'] && a['tree'].sort == b['tree'].sort
  n = a['paths'].size
  climbs = ->(i) { show.(a['paths'][i]).include?('/../') }
  (0...n).to_a.combination(2) { |i, j| pairs += 1
    %w[PathList CollectionIndex].each { |what| s = [a, b].map { |x| x[what][i] == x[what][j] && !x[what][i].nil? && !x[what][i].is_a?(String) }; next if s[0] == s[1]
      t = a['truth']; entry = t['entry'][i] && t['entry'][i] == t['entry'][j]; file = t['file'][i] && t['file'][i] == t['file'][j]
      truth = entry ? 'one entry' : (file ? 'two links, or a link and its target' : (t['entry'][i].nil? || t['entry'][j].nil? ? 'one names no file' : 'two files'))
      groups[[what, s[0] ? 'one' : 'two', s[1] ? 'one' : 'two', truth, [i, j].any?(&climbs) ? 'with `..`' : 'no `..`']] << [a['tree'].size + a['paths'][i].size + a['paths'][j].size, a, [i, j]] } }
  a['some'].each_index { |k| n.times { |i| next if a['contains'][k][i] == b['contains'][k][i]; r = a['truth']['below'][k][i]
    groups[['contains?', a['contains'][k][i].to_s, b['contains'][k][i].to_s, r.nil? ? 'names no file' : "really #{r ? 'below' : 'outside'}", climbs.(i) ? 'with `..`' : 'no `..`']] << [a['tree'].size + a['paths'][i].size, a, [i], k] } }
  n.times { |i| %w[PathList trailing].each { |w| x, y = a[w][i], b[w][i]; next if w == 'PathList' && [x, y].none? { |v| v.is_a?(String) } ; next if x == y; groups[["#{w}, one path", x.to_s, y.to_s, '', '']] << [a['tree'].size, a, [i]] } }
end
puts "#{runs} trees from seed #{seed}, #{answers[0].sum { |a| a['paths'].size }} spellings, #{pairs} pairs", '', '| Asked | Before | After | On the disk | Spelling | Cases | Smallest |', "|#{' --- |' * 7}"
groups.sort_by { |k, v| [k[0], -v.size] }.each { |k, v| _, a, at, d = v.min_by(&:first)
  puts "| #{[*k, v.size].join(' | ')} | #{at.map { |i| "`#{show.(a['paths'][i])}`" }.join(' and ')}#{" in `#{show.(a['some'][d])}`" if d}, where #{a['tree'].map { |t| "`#{show.(t)}`" }.grep(/->/).join(', ')} |" }
puts 'No difference.' if groups.empty?
