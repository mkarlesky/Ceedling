# Shrinks a project of OUT/found to its smallest form that still shows the same thing.
#
#   ruby trial/campaign/shrink.rb --master DIR --branch DIR --want KIND [--text TEXT] [-j N] -o OUT.yml FOUND.yml
#
# KIND is stops (master passes, the branch doesn't), wrong (the branch builds and shows TEXT, as "Expected 1 Was 2"),
# differs (both pass and an object or a read differs), fixed (master doesn't pass and the branch does),
# or both_wrong (both build and show TEXT). A cut that makes a source invalid C is refused, whatever it shows.
require_relative 'run'

module Campaign
  class Shrinker
    def initialize(checkouts, shims, cc, dir, want, text, jobs)
      @want, @text, @jobs, @dir = want, text, jobs, dir
      @benches = Array.new(jobs) { |i| Bench.new("#{dir}/s#{i}", checkouts, shims, cc) }
      @seen = {}
    end

    def shows?(bench, tree, settings)
      return false unless valid?(bench, tree, settings)
      case @want
      when 'wrong'      then shown?(bench.build(tree, settings, 'branch'))
      when 'both_wrong' then shown?(bench.build(tree, settings, 'master')) && shown?(bench.build(tree, settings, 'branch'))
      else
        m = bench.build(tree, settings, 'master'); return false if @want == 'fixed' ? m[:ok] : !m[:ok]
        b = bench.build(tree, settings, 'branch')
        { 'stops' => !b[:ok], 'fixed' => b[:ok], 'differs' => b[:ok] && Campaign.differences(m, b).any? }.fetch(@want) && (@text.nil? || (b[:out] + m[:out]).include?(@text))
      end
    end

    def shown?(build) = build[:out].include?(@text)

    # Every source must still compile plainly, by the project's own search paths
    def valid?(bench, tree, settings)
      dir = "#{bench.app}_plain"; FileUtils.rm_rf(dir)
      tree.each { |f, t| FileUtils.mkdir_p(File.dirname("#{dir}/#{f}")); File.write("#{dir}/#{f}", t) }
      search = Campaign.expand(settings.dig(:paths, :include) || ['src/**'], tree.keys)
      flags  = Array(settings.dig(:defines, :test)).map { |d| "-D#{d}" } + search.map { |s| "-I#{s}" }
      tree.keys.select { |f| f.end_with?('.c') && !f.start_with?('test/') && !f.include?('/old/') }.all? do |f|
        system('gcc', '-fsyntax-only', '-w', '-Werror=implicit-function-declaration', '-Werror=implicit-int', *flags, f, chdir: dir, out: File::NULL, err: File::NULL)
      end
    end

    # The first of `cuts` that still shows it. Tries as many at a time as there are processors.
    def first(cuts, settings)
      cuts.each_slice(@jobs) do |slice|
        pids = slice.each_with_index.map { |(tree, set), i| fork { exit!(shows?(@benches[i], tree, set || settings) ? 0 : 1) } }
        good = pids.map { |p| Process.wait2(p)[1].success? }
        return slice[good.index(true)] if good.any?
      end
      nil
    end

    def run(tree, settings)
      raise 'the project does not show it' unless shows?(@benches[0], tree, settings)
      loop do
        size = tree.values.sum { |t| t.lines.size } + tree.size + YAML.dump(settings).size
        # Whole modules, whole files, then runs of lines, longest first, then parts of a line, then settings
        while (hit = first(modules(tree), settings)) do tree = hit[0] end
        while (hit = first(tree.keys.map { |f| [tree.reject { |k, _| k == f }, nil] }, settings)) do tree = hit[0] end
        [16, 8, 4, 2, 1].each do |n|
          loop do
            cuts = tree.flat_map { |f, t| l = t.lines; (0...l.size).step(n).filter_map { |i| n > 1 && l.size < n ? nil : [tree.merge(f => (l[0...i] + l[(i + n)..].to_a).join), nil] } }
            # The two ends of an #if or a guard go together
            cuts += tree.flat_map { |f, t| pairs(t.lines).map { |x| [tree.merge(f => t.lines.reject.with_index { |_, i| x.include?(i) }.join), nil] } } if n == 1
            hit = first(cuts, settings) or break
            tree = hit[0]
          end
        end
        while (hit = first(terms(tree), settings)) do tree = hit[0] end
        while (hit = first(smaller(settings).map { |s| [tree, s] }, settings)) do settings = hit[1] end
        break if tree.values.sum { |t| t.lines.size } + tree.size + YAML.dump(settings).size == size
      end
      [tree, settings]
    end

    # Each module gone, with every line that names it, and with each sum's terms that do
    def modules(tree)
      tree.keys.map { |f| File.basename(f, '.*') }.uniq.reject { |n| n.start_with?('test_') }.flat_map do |n|
        rest  = tree.reject { |f, _| File.basename(f, '.*') == n }
        named = /\b(mock_|test_|test_view_)?#{n}\d*(_|\.h|\b)/i
        [rest.transform_values { |t| t.lines.reject { |l| l =~ named }.join },
         rest.transform_values { |t| t.lines.map { |l| l.gsub(/ \+ #{n}\d*_\w+(\([^()]*\))?/, '') }.reject { |l| l =~ named }.join }].map { |x| [x, nil] }
      end
    end

    # One term of a sum gone. It changes the value a test expects, so it only helps where that value isn't in the text wanted.
    def terms(tree)
      return [] if @text&.start_with?('Expected')
      tree.flat_map { |f, t| t.enum_for(:scan, / \+ (?:\w+(?:\([^()]*\)[\w()]*)?|\(int\)sizeof\([^()]*\))/).map { m = Regexp.last_match; [tree.merge(f => t[0...m.begin(0)] + t[m.end(0)..]), nil] } }
    end

    def pairs(lines)
      open = []; out = []
      lines.each_with_index do |l, i|
        open << [i] if l =~ /^#if/
        open.last << i if l =~ /^#e(lse|ndif)/ && open.any?
        (set = open.pop; out << set; out << (set + [set[0] + 1])) if l =~ /^#endif/ && open.any?
      end
      out
    end

    def smaller(s)
      cuts = []
      s.each { |k, v| cuts << s.reject { |x, _| x == k }; v.each { |k2, v2| cuts << s.merge(k => v.reject { |x, _| x == k2 }); v2.each { |e| cuts << s.merge(k => v.merge(k2 => v2 - [e])) } if v2.is_a?(Array) && v2.size > 1 } if v.is_a?(Hash) }
      cuts
    end
  end

  def self.expand(list, files)
    dirs = files.flat_map { |f| d = File.dirname(f).split('/'); (1..d.size).map { |n| d.first(n).join('/') } }.uniq
    list.each_with_object([]) do |e, out|
      if e.start_with?('-:') then out.delete(e[2..])
      elsif e.end_with?('/**') then out.concat(dirs.select { |d| d == e[0..-4] || d.start_with?(e[0..-3]) }.sort_by { |d| d.split('/') })
      else out << e
      end
    end.uniq
  end
end

opts = { jobs: 4, cc: 'gcc13', want: 'stops' }
OptionParser.new do |o|
  o.on('--master X') { |v| opts[:master] = File.expand_path(v) }
  o.on('--branch X') { |v| opts[:branch] = File.expand_path(v) }
  o.on('--want X') { |v| opts[:want] = v }
  o.on('--text X') { |v| opts[:text] = v }
  o.on('--cc X') { |v| opts[:cc] = v }
  o.on('-j N', Integer) { |v| opts[:jobs] = v }
  o.on('-o X') { |v| opts[:out] = File.expand_path(v) }
end.parse!
spec = YAML.load_file(ARGV[0], permitted_classes: [Symbol])
Dir.mktmpdir('shrink') do |dir|
  tree, settings = Campaign::Shrinker.new({ 'master' => opts[:master], 'branch' => opts[:branch] }, ENV.fetch('TRIAL_SHIMS'), opts[:cc], dir, opts[:want], opts[:text], opts[:jobs]).run(spec['tree'], spec['project'])
  File.write(opts[:out], YAML.dump('note' => "#{opts[:want]} #{opts[:text]}", 'project' => settings, 'tree' => tree))
  puts YAML.dump(settings), tree.map { |f, t| "=== #{f}\n#{t}" }
end
