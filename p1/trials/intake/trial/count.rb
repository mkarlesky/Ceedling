# count.rb   Preload with `ruby -r./trial/count.rb`: how often a whole command asks PathRef and the disk, and for which files most.
$asked = Hash.new(0); $lock = Mutex.new; $from = Hash.new(0)
watch = TracePoint.new(:end) { |t|
  next unless t.self.is_a?(Class) && t.self.name == 'PathRef'
  watch.disable
  class << PathRef
    prepend(Module.new { def key(a) = ($lock.synchronize { $asked[a] += 1; $from[caller_locations(1, 14).map { |l| "#{File.basename(l.path, '.rb')}##{l.base_label}" }.find { |l| l !~ /count#|path_ref|listed_path|matchinator|path_list|collection_index/ }] += 1 }; super) })
  end }
watch.enable
at_exit { n = $asked.values.sum; $stderr.puts "COUNT keys asked #{n}, for #{$asked.size} paths, most for one path #{$asked.values.max} (#{PathRef.of($asked.max_by(&:last).first, source: :list).relative}); #{PathRef.stats.map { |k, v| "#{k} #{v}" }.join(', ')}; from #{$from.sort_by { |_, v| -v }.first(6).map { |k, v| "#{k} #{v}" }.join(', ')}" if n.positive? }
