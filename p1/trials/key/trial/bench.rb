# trial/bench.rb <ceedling tree>
# Step 6. Time, each the median of 5 in this process with an empty memo, and every call that asks the disk.
require 'tmpdir'; require 'fileutils'; require 'benchmark'; require 'stringio'; require 'constructor'
$LOAD_PATH.unshift "#{File.expand_path(ARGV[0])}/lib"
%w[rake ceedling/constants ceedling/filesystem/path_matcher ceedling/paths/path_list ceedling/paths/collection_index ceedling/preprocess/preprocessinator_line_marker_includes_extractor ceedling/dependencies/gcc_dependency_parser].each { |f| require f }
W = File.realpath(Dir.mktmpdir); Dir.chdir(W); WorkingDir.remember(W)
FILES = 5000.times.map { |i| f = "src/m#{i / 50}/drv#{i}.c"; FileUtils.mkdir_p(File.dirname(f)); File.write(f, ''); f }
MADE  = 5000.times.map { |i| "build/test/out/t#{i / 50}/drv#{i}.o" } # not on the disk
X = PreprocessinatorLineMarkerIncludesExtractor.new(include_factory: nil, file_wrapper: nil)
fresh = -> { PathRef.reset if defined?(PathRef); ProjectPaths.instance_variable_get(:@absolutes).clear }
DISK = %i[realpath exist? file? directory? symlink? lstat stat readlink children entries expand_path]
count = ->(&b) { h = Hash.new(0); t = TracePoint.new(:c_call) { |e| h["#{e.self}.#{e.method_id}"] += 1 if [File, Dir].include?(e.self) && DISK.include?(e.method_id) && e.method_id != :expand_path }; t.enable(&b); h.sort.map { |k, v| "#{v} #{k}" }.join(', ').then { |s| s.empty? ? 'none' : s } }
say = ->(title, fresh_each: true, &b) { fresh.(); ts = 5.times.map { fresh.() if fresh_each; GC.start; Benchmark.realtime(&b) }; fresh.() if fresh_each; puts "| #{title} | #{(ts.sort[2] * 1000).round(1)} | #{count.(&b)} |" }
puts '| Work | ms | Calls that ask the disk |', '| --- | --- | --- |'
out = ->(names) { 50_000.times.map { |i| "# #{i % 90 + 1} \"#{names[i % names.size]}\" #{i.even? ? 1 : 2}\nint x;\n" }.join }
one = out.(FILES.first(200)); many = out.(FILES); climb = out.(FILES.first(200).map { |f| f.sub('/', '/m0/../') })
say.('50,000 markers in one output, 200 files') { X.send(:parse_markers, StringIO.new(one)) }
say.('50,000 markers in one output, 5,000 files') { X.send(:parse_markers, StringIO.new(many)) }
say.('the first, each name with an inner `..`') { X.send(:parse_markers, StringIO.new(climb)) }
if defined?(PathRef)
  say.('50,000 `PathRef.of`, marker, spelling alone') { 50_000.times { |i| PathRef.of(FILES[i % 200], source: :marker).spelling } }
  say.('50,000 `PathRef.of`, marker, with the key') { 50_000.times { |i| PathRef.of(FILES[i % 200], source: :marker).key } }
end
d = "x.o: #{FILES.first(200).join(" \\\n ")}\n"; say.('250 `.d` files of 200 names') { 250.times { GccDependencyParser.new.parse(d) } }
say.('a `PathList` of 5,000 files on the disk') { PathList.new(FILES) }
say.('the same again, memo filled', fresh_each: false) { PathList.new(FILES) }
list = PathList.new(FILES); say.('5,000 lookups in it', fresh_each: false) { FILES.each { |f| list.include?(f) or raise } }
say.('a `PathList` of 5,000 objects not made yet') { PathList.new(MADE) }
none = PathList.new(MADE); say.('5,000 lookups in it', fresh_each: false) { MADE.each { |f| none.include?(f) or raise } }
say.('a `CollectionIndex` of 5,000', fresh_each: false) { CollectionIndex.new(list) }
index = CollectionIndex.new(list); say.('5,000 `trailing` lookups', fresh_each: false) { FILES.each { |f| index.trailing(File.basename(f)) } }
say.('one file, first time') { PathList.new([FILES[7]]) }
say.('one file, asked again', fresh_each: false) { PathList.new([FILES[7]]) }
