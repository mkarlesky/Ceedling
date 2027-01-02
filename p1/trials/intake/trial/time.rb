# time.rb <ceedling tree>   Step 14: 50,000 line-marker intakes, and a PathList of 5,000 paths with 5,000 lookups.
root = ARGV[0]; $LOAD_PATH.unshift "#{root}/lib", "#{root}/vendor/cmock/lib"
require 'constructor'; require 'tmpdir'; require 'fileutils'; require 'stringio'
require 'ceedling/constants'; require 'ceedling/encodinator'; require 'ceedling/paths/collection_index'; require 'ceedling/preprocess/preprocessinator_line_marker_includes_extractor'
best = ->(n = 5, &b) { Array.new(n) { PathRef.reset if defined?(PathRef); ListedPath.place('x'); GC.start; a = Process.clock_gettime(Process::CLOCK_MONOTONIC); b.call; (Process.clock_gettime(Process::CLOCK_MONOTONIC) - a) * 1000 }.min.round(1) }
def calls(names) # every disk read Ruby makes while the block runs
  count = Hash.new(0); t = TracePoint.new(:c_call) { |e| count[e.method_id] += 1 if names.include?(e.method_id) && [File, Dir, IO].any? { |c| e.self == c } }; t.enable { yield }; count
end
Dir.mktmpdir do |d| Dir.chdir(d) do
  WorkingDir.forget
  files = Array.new(5000) { |i| dir = "src/m#{i / 50}"; FileUtils.mkdir_p(dir); "#{dir}/f#{i}.c".tap { |f| File.write(f, '') } }
  missing = files.map { |f| "build/out/#{f}.o" }
  ext = PreprocessinatorLineMarkerIncludesExtractor.allocate
  markers = Array.new(50_000) { |i| %(# #{i} "#{files[i % 400]}" 1\n) }; climbing = markers.map { |m| m.sub('"src/', '"src/../src/') }
  one_each = 200.times.map { |k| markers[k * 250, 250] }
  waiting = files.map { |f| "out/#{f}.o" }; waiting.each { |f| FileUtils.mkdir_p(File.dirname(f)) }
  list = PathList.new(files); lists = { 'files that exist' => files, 'objects not made yet, directories there' => waiting, 'objects not made yet, nor their directories' => missing }
  rows = { '50,000 markers, one output' => -> { ext.send(:parse_markers, StringIO.new(markers.join)) }, '50,000 markers, 200 outputs' => -> { one_each.each { |m| ext.send(:parse_markers, StringIO.new(m.join)) } },
           '50,000 markers with `..`, 200 outputs' => -> { climbing.each_slice(250) { |m| ext.send(:parse_markers, StringIO.new(m.join)) } } }
  rows['50,000 `PathRef.of( marker ).key`'] = -> { markers.each { |m| PathRef.of(m[/"(.*)"/, 1], source: :marker).key } } if defined?(PathRef)
  lists.each { |n, l| rows["`PathList` of 5,000 #{n}"] = -> { PathList.new(l) }; rows["5,000 lookups in it, #{n}"] = [-> { PathList.new(l) }, ->(x) { l.each { |f| x.include?(f) } }] }
  rows['`CollectionIndex` of 5,000, 5,000 `exact`'] = -> { x = CollectionIndex.new(list); files.each { |f| x.exact(f) } }
  rows.each do |name, work|
    if work.is_a?(Array)
      ms = Array.new(5) { PathRef.reset if defined?(PathRef); x = work[0].call; a = Process.clock_gettime(Process::CLOCK_MONOTONIC); work[1].call(x); (Process.clock_gettime(Process::CLOCK_MONOTONIC) - a) * 1000 }.min.round(1)
      PathRef.reset if defined?(PathRef); x = work[0].call; n = calls(%i[realpath lstat stat symlink? directory? exist? children]) { work[1].call(x) }
    else
      ms = best.(3, &work); PathRef.reset if defined?(PathRef); n = calls(%i[realpath lstat stat symlink? directory? exist? children], &work)
    end
    puts "#{name}|#{ms}|#{n.map { |k, v| "#{k} #{v}" }.join(', ')}"
  end
end end
