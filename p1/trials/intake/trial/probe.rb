# probe.rb <prototype tree> [folding dir]   Step 6: what the probe says, and what it costs.
# `naive` is the draft's probe as written: stat an entry under its swapped spelling and compare the two results.
$LOAD_PATH.unshift "#{ARGV[0]}/lib"; require 'tmpdir'; require 'fileutils'; require 'ceedling/paths/path_ref'
def naive(dir)
  name = Dir.children(dir).sort.find { |n| n.swapcase != n } or return nil
  a = File.stat(File.join(dir, name)); b = File.stat(File.join(dir, name.swapcase)) rescue (return false)
  [a.dev, a.ino] == [b.dev, b.ino]
rescue SystemCallError then nil
end
say = ->(x) { x.nil? ? 'asks the parent' : (x ? 'folds' : 'keeps') }
CASES = {
  'empty' => ->(d) {}, 'no cased letter' => ->(d) { File.write("#{d}/01.2", '') }, 'one file' => ->(d) { File.write("#{d}/a.c", '') },
  '`a.c` and `A.C`, two files' => ->(d) { %w[a.c A.C].each { |n| File.write("#{d}/#{n}", n) } },
  '`a.c` and `A.C`, hard links to one file' => ->(d) { File.write("#{d}/a.c", ''); File.link("#{d}/a.c", "#{d}/A.C") },
  '`A.C` a link to `a.c`' => ->(d) { File.write("#{d}/a.c", ''); File.symlink('a.c', "#{d}/A.C") },
  '`INC` a link to `inc/`, a shim for Windows code' => ->(d) { Dir.mkdir("#{d}/inc"); File.symlink('inc', "#{d}/INC") },
  'a dangling link alone' => ->(d) { File.symlink('nowhere', "#{d}/a.c") },
  '`Straße.h`' => ->(d) { File.write("#{d}/Straße.h", '') }, '`Straße.h` and `sTRASSE.H`, hard links' => ->(d) { File.write("#{d}/Straße.h", ''); File.link("#{d}/Straße.h", "#{d}/sTRASSE.H") },
  '`ı` alone' => ->(d) { File.write("#{d}/ı", '') }, '`ı` and `I`' => ->(d) { File.write("#{d}/ı", ''); File.write("#{d}/I", '') },
  'a name that is no UTF-8' => ->(d) { File.write("#{d}/\xF1a".b, '') },
  'unreadable' => ->(d) { File.write("#{d}/a.c", ''); File.chmod(0, d) }, 'listed, but not entered (mode 444)' => ->(d) { File.write("#{d}/a.c", ''); File.chmod(0o444, d) },
  'entered, but not listed (mode 111)' => ->(d) { File.write("#{d}/a.c", ''); File.chmod(0o111, d) },
}
Process::UID.change_privilege(65534) rescue nil if Process.uid.zero? && ENV['AS_NOBODY']
roots = { 'keeps' => ENV['KEEP'] || Dir.mktmpdir }; roots['folds'] = ARGV[1] if ARGV[1]
roots.each do |truth, root|
  puts "\nA directory whose file system #{truth} case:\n\n| Directory holds | Prototype | Draft's probe, read literally |", '| --- | --- | --- |'
  CASES.each_with_index do |(name, make), i|
    d = "#{root}/p#{i}"; FileUtils.rm_rf(d); FileUtils.mkdir_p(d)
    begin make.(d) rescue next puts("| #{name} | can't exist there | |") end
    mark = ->(x) { (x == true && truth == 'keeps') || (x == false && truth == 'folds') ? "**#{say.(x)}, wrong**" : say.(x) }
    puts "| #{name} | #{mark.(PathRef.probe(d))} | #{mark.((naive(d) rescue nil))} |"
    File.chmod(0o755, d)
  end
end
puts "\n| Downcase | Result |", '| --- | --- |', "| `Straße.h` / `STRASSE.h` | #{'Straße.h'.downcase} / #{'STRASSE.h'.downcase} |", "| `I` / `ı` / `İ` | #{'I'.downcase} / #{'ı'.downcase} / #{'İ'.downcase.inspect} |", "| `K` (Kelvin) | #{"\u212A".downcase == 'k' ? 'k, as the letter' : 'kept'} |", "| `é` composed and decomposed | #{"\u00e9".downcase == "e\u0301".downcase ? 'one' : 'two'} |"
# cost
Dir.mktmpdir do |t|
  2000.times { |i| FileUtils.mkdir_p("#{t}/d#{i / 50}/s#{i}"); 20.times { |j| File.write("#{t}/d#{i / 50}/s#{i}/file#{j}.h", '') } }
  dirs = Dir["#{t}/d*/s*"]; clock = -> { Process.clock_gettime(Process::CLOCK_MONOTONIC) }
  Dir.children(dirs[0]); a = clock.(); dirs.each { |d| PathRef.probe(d) }; b = clock.()
  PathRef.reset; dirs.each { |d| PathRef.folds?(d) }; c = clock.(); dirs.each { |d| PathRef.folds?(d) }; e = clock.()
  puts "\n2,000 directories of 20 files: probe #{((b - a) * 1000).round(1)} ms, `folds?` with its table #{((c - b) * 1000).round(1)} ms, asked again #{((e - c) * 1000).round(2)} ms"
end
