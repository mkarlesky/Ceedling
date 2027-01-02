# trial/mounts.rb   (as root, with ciopfs installed)
# Step 2. Directories where the probe, or an answer it took from a parent, is wrong: mounts of another case rule.
require 'tmpdir'; require 'fileutils'
$LOAD_PATH.unshift File.expand_path('../lib', __dir__)
%w[ceedling/paths/path_ref ceedling/paths/path_list].each { |f| require f }
W = File.realpath(Dir.mktmpdir); Dir.chdir(W); WorkingDir.remember(W)
%w[proj/src back keepback proj/src/vendor proj/back].each { |d| FileUtils.mkdir_p(d) }; File.write('proj/src/Main.c', '')
abort 'no ciopfs' unless system('ciopfs', "#{W}/back", "#{W}/proj/src/vendor")     # a folding disk inside a keeping one
SAY = { true => 'folds', false => 'keeps' }
v = "#{W}/proj/src/vendor"
puts '| Step | `vendor/` | `Foo.h` and `FOO.H` there | Files on the disk |', '| --- | --- | --- | --- |'
say = ->(step) { puts "| #{step} | #{SAY[PathRef.folds?(v)]} | #{PathList.new(["#{v}/Foo.h", "#{v}/FOO.H"]).size == 1 ? 'one entry' : 'two entries'} | #{Dir.children(v).sort.join(', ')} |" }
say.('folding mount, empty, first asked'); File.write("#{v}/Foo.h", ''); say.('`Foo.h` is written, same run'); PathRef.reset; say.('the next run')
# and the other way round: a keeping disk inside the folding one
Dir.mkdir("#{v}/wsl"); k = "#{v}/wsl"; system('mount', '-t', 'tmpfs', 'none', k) or abort 'no tmpfs'
say = ->(step) { l = PathList.new(Dir.children(k).sort.map { |n| "#{k}/#{n}" }); puts "| #{step} | #{SAY[PathRef.folds?(k)]} | #{l.size} of #{Dir.children(k).size} files listed | #{Dir.children(k).sort.join(', ')} |" }
puts '', '| Step | `wsl/` | A list of every file there | Files on the disk |', '| --- | --- | --- | --- |'
PathRef.reset; say.('keeping mount, empty, first asked'); File.write("#{k}/foo.h", ''); File.write("#{k}/Foo.h", ''); say.('a hook writes `foo.h` and `Foo.h`, same run'); PathRef.reset; say.('the next run')
d = k; Dir.mkdir("#{d}/u"); k = "#{d}/u"; File.write("#{k}/é.h", ''); File.write("#{k}/É.h", ''); PathRef.reset; PathRef.folds?(d); say.('`u/` holds only `é.h` and `É.h`, in `wsl/` that keeps')
system('umount', d); Dir.mkdir("#{v}/w2"); k = "#{v}/w2"; system('mount', '-t', 'tmpfs', 'none', k); File.write("#{k}/é.h", ''); File.write("#{k}/É.h", ''); PathRef.reset
say.('keeping mount whose only files are `é.h` and `É.h`'); system('umount', k); system('umount', v)
