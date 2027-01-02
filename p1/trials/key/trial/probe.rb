# trial/probe.rb [folding dir]
# Step 3. What the probe says of hard directories, what the draft's wording would say, and what it costs.
require 'tmpdir'; require 'fileutils'; require 'benchmark'; require 'etc'; require 'find'
$LOAD_PATH.unshift File.expand_path('../lib', __dir__)
%w[ceedling/paths/path_ref ceedling/paths/path_list].each { |f| require f }
FOLD = ARGV[0]
# PATHS.md's wording: stat an entry under a swapped spelling, and compare it with the entry's own
def draft(dir)
  name = Dir.children(dir).find { |n| n.swapcase != n } or return nil
  a = File.stat("#{dir}/#{name}"); b = File.stat("#{dir}/#{name.swapcase}"); [a.dev, a.ino] == [b.dev, b.ino]
rescue Errno::ENOENT then false
rescue SystemCallError then nil
end
W = Dir.mktmpdir; File.chmod(0755, W); File.write("#{W}/Cased", '')
SAY = { true => 'folds', false => 'keeps', nil => "can't tell" }
def row(title, root, truth)
  d = "#{root}/d#{rand(10**9)}"; Dir.mkdir(d); yield d
  PathRef.reset
  puts "| #{title} | #{truth} | #{SAY[PathRef.probe(d)]} | #{SAY[PathRef.folds?(d)]} | #{SAY[draft(d)]} |"
end
puts '| Directory | The disk | The probe | The answer used | By the draft\'s wording |', "|#{' --- |' * 5}"
w = ->(*names) { ->(d) { names.each { |n| File.write("#{d}/#{n}", n) } } }
[['one cased name', w.('foo.h')], ['empty', w.()], ['no cased letter', w.('123', '_4.5')], ['`Foo.h` and `fOO.H`, two files', w.('Foo.h', 'fOO.H')], ['`Straße.h` alone', w.('Straße.h')], ['`ı` alone', w.('ı')],
 ['`É.h` and `é.h`, two files', w.('É.h', 'é.h')], ['`Foo.h`, and `fOO.H` a hard link to it', ->(d) { File.write("#{d}/Foo.h", ''); File.link("#{d}/Foo.h", "#{d}/fOO.H") }],
 ['`Foo.h`, and `fOO.H` a symlink to it', ->(d) { File.write("#{d}/Foo.h", ''); File.symlink('Foo.h', "#{d}/fOO.H") }], ['a dangling link `Foo`', ->(d) { File.symlink('nowhere', "#{d}/Foo") }]].each { |t, f| row(t, W, 'keeps', &f) }
if FOLD
  [['one cased name', w.('Foo.h')], ['empty', w.()], ['no cased letter', w.('123')], ['`Straße.h` alone', w.('Straße.h')], ['a dangling link `Foo`', ->(d) { File.symlink('nowhere', "#{d}/Foo") }]].each { |t, f| row(t, FOLD, 'folds', &f) }
end
if Process.uid.zero?
  d = "#{W}/shut"; Dir.mkdir(d); File.write("#{d}/foo.h", ''); File.chmod(0711, d); e = "#{W}/shut2"; Dir.mkdir(e); File.write("#{e}/foo.h", ''); File.chmod(0600, e)
  $stdout.flush
  pid = fork { Process::UID.change_privilege(Etc.getpwnam('nobody').uid); PathRef.reset
    [[d, 'unreadable, can be entered'], [e, "can't be entered"]].each { |x, t| puts "| #{t} (as another user) | keeps | #{SAY[PathRef.probe(x)]} | #{SAY[PathRef.folds?(x)]} | - |" } }
  Process.wait(pid)
end
# Every directory of this machine, /proc and /sys too
n = 0; wrong = []; told = Hash.new(0)
seen = ->(top, limit) { Find.find(top) { |p| next unless File.lstat(p).directory? rescue next
  Find.prune if FOLD && p.start_with?(File.dirname(FOLD)); n += 1; a = PathRef.probe(p); told[a] += 1; wrong << p if a; break if (limit -= 1) < 0 } }
PathRef.reset; %w[/proc /sys /dev /usr /etc /var /opt].each { |t| seen.(t, 12_000) }
puts '', "#{n} directories of this machine: #{told[false]} keep, #{told[nil]} can't tell, #{wrong.size} fold, #{wrong.map { |p| p.gsub(/\d+/, "<pid>") }.uniq}"
# Cost
def cost(title, dirs)
  t = Benchmark.realtime { PathRef.reset; dirs.each { |x| PathRef.folds?(x) } }; probes = PathRef.stats[:probe]
  again = Benchmark.realtime { dirs.each { |x| PathRef.folds?(x) } }
  puts "| #{title} | #{dirs.size} | #{probes} | #{(t * 1000).round(1)} | #{(again * 1000).round(1)} |"
end
puts '', '| Directories | Asked | Probed | First, ms | Again, ms |', "|#{' --- |' * 5}"
mk = ->(root, files) { top = Dir.mktmpdir(nil, root); (0...2000).map { |i| x = "#{top}/m#{i / 50}/d#{i}"; FileUtils.mkdir_p(x); files.times { |j| File.write("#{x}/f#{j}.c", '') }; x } }
cost('5 files each', mk.(W, 5)); cost('50 files each', mk.(W, 50)); cost('empty', mk.(W, 0)); cost('5 files each, folding disk', mk.(FOLD, 5)) if FOLD
big = Dir.mktmpdir(nil, W); 20_000.times { |j| File.write("#{big}/f#{j}.c", '') }; cost('one of 20,000 files', [big])
