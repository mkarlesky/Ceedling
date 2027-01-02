# trial/fuzz.rb <before tree> <after tree> [trees=400] [seed=1] [planted]
# TMPDIR=<folding dir> FUZZ_FOLDS=1 asks the same on a folding disk.
# Step 5. Makes random trees and spellings, asks both versions which spellings are one file, and groups what
# differs by cause. Each cause keeps its smallest case. `planted` makes the after side wrong in one known way first.
require 'tmpdir'; require 'fileutils'; require 'json'; require 'open3'; require 'pathname'
if ARGV[0] == 'ask' # one version, answering every tree of the file ARGV[2]
  $LOAD_PATH.unshift "#{ARGV[1]}/lib"
  %w[ceedling/paths/path_list ceedling/paths/collection_index ceedling/paths/matchinator ceedling/filesystem/working_dir].each { |f| require f }
  out = JSON.parse(File.read(ARGV[2])).map do |t|
    Dir.chdir(t['dir']); WorkingDir.remember(t['dir']); PathRef.reset if defined?(PathRef)
    s = t['spellings']
    list  = PathList.new(s); index = CollectionIndex.new(list)
    { 'list'  => s.combination(2).map { |a, b| PathList.new([a, b]).size == 1 },
      'size'  => list.size,
      'index' => s.product(s).map { |a, b| CollectionIndex.new(PathList.new([a])).exact(b) ? true : false },
      'tail'  => s.map { |a| index.trailing(a).sort },
      'below' => t['dirs'].product(s).map { |d, a| Matchinator.subpath_below(d, a) } }
  end
  if ARGV[3] == 'planted' then k = out.index { |o| o['list'].include?(true) }; i = out[k]['list'].index(true); out[k]['list'][i] = false; warn "planted: tree #{k}, pair #{i}" end
  puts JSON.dump(out); exit
end
before, after, count, seed, planted = ARGV; R = Random.new((seed || 1).to_i); count = (count || 400).to_i
ROOT = File.realpath(Dir.mktmpdir); NAMES = ['a.c', 'A.c', 'b.h', 'B.h', 'a b.c', ' a.c', 'a.c ', 'é.c', 'É.c', 'x#1.c', 'q$.c', 'a\\b.c', 'z[1].c', '+:a.c', '~a.c', 'a..c', 'Straße.c']
DIRS = ['src', 'Src', 'lib', 'd e', 'é', 's.r', '...', 'x']
pick = ->(a) { a[R.rand(a.size)] }
trees = count.times.map do |i|
  w = "#{ROOT}/#{i}/p"; FileUtils.mkdir_p(w); FileUtils.mkdir_p("#{ROOT}/#{i}/out/in"); File.write("#{ROOT}/#{i}/out/in/a.c", '')
  ds = ['.']; (2 + R.rand(4)).times { d = File.join(pick.(ds), pick.(DIRS)); next if File.symlink?("#{w}/#{d}"); FileUtils.mkdir_p("#{w}/#{d}"); ds |= [d] }
  fs = (2 + R.rand(5)).times.map { f = File.join(pick.(ds), pick.(NAMES)); File.write("#{w}/#{f}", f) unless File.exist?("#{w}/#{f}"); f }.uniq
  R.rand(4).times do |n| # links, to a directory, a file, nothing, or outside, relative or absolute
    at = File.join(pick.(ds), ['lnk', 'L2', 'a.c', 'b.h'][R.rand(4)]); next if File.exist?("#{w}/#{at}") || File.symlink?("#{w}/#{at}")
    to = case R.rand(5) when 0, 1 then pick.(ds) when 2 then pick.(fs) when 3 then 'gone' else '../out/in' end
    full = File.expand_path("#{w}/#{to}"); File.symlink(R.rand(2).zero? ? full : Pathname.new(full).relative_path_from(Pathname.new(File.realpath(File.dirname("#{w}/#{at}")))).to_s, "#{w}/#{at}")
    File.directory?("#{w}/#{at}") ? (ds |= [at]; fs |= Dir.children("#{w}/#{at}").reject { |c| File.directory?("#{w}/#{at}/#{c}") }.first(2).map { |c| "#{at}/#{c}" }) : fs |= [at]
  end
  vary = ->(f) do
    d, b = File.split(f)
    case R.rand(9)
    when 0 then f when 1 then f.delete_prefix('./') when 2 then "#{w}/#{f}" when 3 then f.gsub('/', '//')
    when 4 then File.join(d, '.', b) when 5 then o = pick.(ds); File.join(o, *(['..'] * o.split('/').count { |x| x != '.' }), f)
    when 6 then k = pick.(ds); File.join(d, pick.(DIRS + ['lnk', 'L2']), '..', b) when 7 then b.swapcase == b ? f : File.join(d, b.swapcase) else "../p/#{f}" end
  end
  { dir: w, dirs: ds.sample(4, random: R), spellings: (fs.sample(5, random: R) * 2).map { |f| vary.(f) }.uniq.first(8) }
end
File.write("#{ROOT}/trees.json", JSON.dump(trees))
ask = ->(tree, *more) { o, e, s = Open3.capture3('ruby', __FILE__, 'ask', File.expand_path(tree), "#{ROOT}/trees.json", *more); s.success? or abort(e); warn e unless e.empty?; JSON.parse(o) }
b = Thread.new { ask.(before) }; a = ask.(after, *(planted ? ['planted'] : [])); b = b.value
# The kernel's own answer, for the cause: does the spelling open, which directory holds it, is it a link
real = ->(w, s) { p = s.start_with?('/') ? s : "#{w}/#{s}"; d = (File.realpath(File.dirname(p)) rescue nil); d && "#{d}/#{File.basename(p)}".then { |r| ENV['FUZZ_FOLDS'] ? r.downcase : r } }
linked = ->(w, s) { p = s.start_with?('/') ? s : "#{w}/#{s}"; acc = ''; p.split('/').reject(&:empty?).any? { |x| acc += "/#{x}"; File.symlink?(acc) && File.directory?(acc) } }
filed = ->(w, s) { p = s.start_with?('/') ? s : "#{w}/#{s}"; acc = ''; parts = p.split('/').reject(&:empty?); parts.each_with_index.any? { |x, i| acc += "/#{x}"; File.file?(acc) && i < parts.size - 1 } }
why = ->(w, x, y, now) do
  return_ = [x, y].any? { |s| filed.(w, s) }
  next "a path through a file, which names nothing, #{now ? 'now one' : 'now two'}" if return_
  rx, ry = real.(w, x), real.(w, y); climbs = [x, y].any? { |s| s =~ %r{[^./][^/]*/(.*/)?\.\.(/|\z)|/\.\.\.?/.*\.\.} && linked.(w, s) }
  gone = rx.nil? || ry.nil?
  right = gone ? 'a directory on the way is missing' : ((rx == ry) == now ? 'after agrees with the kernel' : 'BEFORE agrees with the kernel')
  "#{climbs ? '`..` after a directory link' : linked.(w, x) || linked.(w, y) ? 'a directory link' : 'NO LINK'}, #{now ? 'now one' : 'now two'}, #{right}"
end
causes = Hash.new { |h, k| h[k] = [0, nil] }
note = ->(k, c) { causes[k][0] += 1; causes[k][1] = c if causes[k][1].nil? || c.size < causes[k][1].size }
links = ->(w) { Dir.glob("#{w}/**/*", File::FNM_DOTMATCH).select { |p| File.symlink?(p) }.map { |p| "#{p.delete_prefix("#{w}/")} → #{File.readlink(p).sub(w, '<p>')}" }.join(', ') }
pairs = 0
trees.each_with_index do |t, i|
  w = t[:dir]; s = t[:spellings]; brief = ->(x) { x.sub(w, '<p>').inspect }
  s.combination(2).each_with_index { |(x, y), n| pairs += 1; next if b[i]['list'][n] == a[i]['list'][n]; note.(['PathList', why.(w, x, y, a[i]['list'][n])], "#{brief.(x)} and #{brief.(y)}; #{links.(w)}") }
  s.product(s).each_with_index { |(x, y), n| next if b[i]['index'][n] == a[i]['index'][n]; note.(['CollectionIndex#exact', why.(w, x, y, a[i]['index'][n])], "#{brief.(x)} and #{brief.(y)}; #{links.(w)}") }
  s.each_with_index { |x, n| next if b[i]['tail'][n] == a[i]['tail'][n]; same = b[i]['size'] == a[i]['size']; note.(['CollectionIndex#trailing', same ? 'another spelling of a file is the one kept' : 'the list holds another count of files'], "#{brief.(x)}: #{b[i]['tail'][n].map(&brief)} → #{a[i]['tail'][n].map(&brief)}; #{links.(w)}") }
  t[:dirs].product(s).each_with_index do |(d, x), n|
    p, q = b[i]['below'][n], a[i]['below'][n]; next if p == q
    kd = (File.realpath("#{w}/#{d}") rescue nil); kd = kd.downcase if kd && ENV['FUZZ_FOLDS']; kx = real.(w, x); inside = kx && kd && (kx == kd || kx.start_with?("#{kd}/"))
    k = kx.nil? || kd.nil? ? 'a directory on the way is missing' : q.nil? == !inside ? 'after agrees with the kernel' : 'BEFORE agrees with the kernel'
    note.(['Matchinator.subpath_below', "#{p.nil? ? 'now inside' : q.nil? ? 'now outside' : 'another path below'}, #{k}"], "#{brief.(d)} holds #{brief.(x)}: #{p.inspect} → #{q.inspect}; #{links.(w)}")
  end
end
puts "#{count} trees, #{trees.sum { |t| t[:spellings].size }} spellings, #{pairs} pairs, seed #{seed || 1}", '', '| Where | Cause | Times | Smallest case |', '| --- | --- | --- | --- |'
causes.sort_by { |k, (n, _)| [k.first, -n] }.each { |k, (n, c)| puts "| #{k.join(' | ')} | #{n} | #{c} |" }
