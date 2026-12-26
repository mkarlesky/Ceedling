# Builds generated projects with Partials on two checkouts and compares them.
#
#   ruby trial/campaign/run.rb --master DIR --branch DIR --seed N --from A --count N [-j PROCESSORS] -o OUT [--cc gcc13] [--direct]
#
# Each project is built with both checkouts at the same path, one after the other, so equal builds give equal
# objects. For a project the branch alone builds, the branch builds it once more with prints that name each
# function body as it runs and each variable's address, and these are held against the model's prediction.
# OUT/results.jsonl gains one line a project. OUT/found/ holds each project worth a look, in trial/run.rb's form.
require_relative 'generator'
require 'tmpdir'; require 'json'; require 'digest'; require 'optparse'; require 'timeout'

module Campaign
  class Bench
    def initialize(work, checkouts, shims, cc, preload: nil)
      @work, @checkouts, @path = work, checkouts, "#{shims}/#{cc}:#{ENV['PATH']}"
      FileUtils.mkdir_p(@work)
    end

    def app = "#{@work}/app"

    def write(files, settings, checkout)
      FileUtils.rm_rf(app)
      files.each { |f, t| FileUtils.mkdir_p(File.dirname("#{app}/#{f}")); File.write("#{app}/#{f}", t) }
      base = { project: { which_ceedling: checkout, build_root: 'build', use_mocks: true, use_partials: true, use_backtrace: :none,
                          use_test_preprocessor: :all, test_threads: 1, compile_threads: 1 },
               paths: { test: ['test/**'], source: ['src/**'], include: ['src/**'] },
               cmock: { mock_prefix: 'mock_' }, plugins: { enabled: ['report_tests_pretty_stdout'] } }
      File.write("#{app}/project.yml", YAML.dump(base.merge(settings) { |_, a, b| a.is_a?(Hash) ? a.merge(b) : b }))
    end

    def build(files, settings, label, args: [])
      checkout = @checkouts.fetch(label)
      write(files, settings, checkout)
      log = "#{@work}/gcc.log"; FileUtils.rm_f(log)
      env = { 'PATH' => @path, 'GCC_LOG' => log, 'CEEDLING_DECORATORS' => '0', 'BUNDLE_GEMFILE' => "#{checkout}/Gemfile" }
      out, st = Open3.capture2e(env, 'ruby', "#{checkout}/bin/ceedling", *args, 'test:all', chdir: app)
      out = out.dup.force_encoding('UTF-8').scrub
      gcc = File.exist?(log) ? File.readlines(log, encoding: 'UTF-8') : []
      { ok: st.success? && out[/^TESTED:\s+(\d+)/, 1].to_i.positive? && out[/^PASSED:\s+(\d+)/, 1] == out[/^TESTED:\s+(\d+)/, 1],
        exit: st.exitstatus, tested: out[/^TESTED:\s+(\d+)/, 1].to_i, passed: out[/^PASSED:\s+(\d+)/, 1].to_i, out: out,
        second: gcc.grep(/ -c .*-o (\S+)/).select { |l| l.include?('-DCEEDLING_PARTIALS_SECOND_FORM') }.map { |l| l[/-o (\S+)/, 1].sub(%r{\Abuild/test/out/}, '') }.uniq,
        objects: digests(gcc),
        widths: widths,
        reads: Dir.glob("#{app}/build/test/dependencies/**/*.d").to_h { |f| [f.sub("#{app}/build/test/dependencies/", ''), read_files(f)] } }
    end

    # Each object's digest. Ceedling compiles an isolated source from a directory with a random name, which only the
    # debug information holds, so it is taken out of those.
    def digests(gcc)
      moved = gcc.grep(%r{ -c \S*/d\d{8}-\S+ }).map { |l| l[/-o (\S+)/, 1] }
      Dir.glob("#{app}/build/test/out/**/*.o").to_h do |f|
        name = f.delete_prefix("#{app}/")
        (system('objcopy', '-g', f, "#{@work}/plain.o"); f = "#{@work}/plain.o") if moved.include?(name)
        [name.delete_prefix('build/test/out/'), Digest::MD5.file(f).hexdigest]
      end
    end

    # The value each generated header gives a macro that an #if chose, in the first form and in the second
    def widths
      Dir.glob("#{app}/build/test/partials/**/*.h").sort.to_h do |f|
        one, two = File.read(f, encoding: 'UTF-8').split(/^#else\n(?=#(?:ifndef|define) )/, 2)
        [File.basename(f), [one, two].map { |t| t.to_s.scan(/^#define (\w+_WIDTH) (\d+)/).to_h }]
      end
    end

    # What an object read: the project's files and the generated ones, but not the compiler's own
    def read_files(dep)
      File.read(dep, encoding: 'UTF-8').lines.reject { |l| l =~ /\A\S+:\s*\z/ }.join.sub(/\A[^:]*:/, '').scan(/[^\s\\]+/).reject { |f| f.start_with?('/usr') || f.include?('build/vendor/') || f.include?('/unity') }.map { |f| Campaign.clean(f.delete_prefix("#{app}/")) }.uniq.sort
    end

    # Runs the built tests themselves, for the prints a report may leave out
    def tests_output
      Dir.glob("#{app}/build/test/out/**/*.out").sort.map { |x| Open3.capture2e(x, chdir: app).first }.join
    end
  end

  # Why a build stopped, in a word
  def self.why(out)
    first = out.lines.grep(/error:|ERROR:|EXCEPTION|undefined reference|multiple definition|:FAIL|Partial/).map(&:strip)
    text  = first.grep(/error:|undefined reference|multiple definition|:FAIL/).first || out.lines.grep(/ERROR|EXCEPTION/).first || first.first || out.lines.last(3).join
    kind = case text
           when /redefinition|redeclar|conflicting types|previous/ then 'twice'
           when /unknown type name|undeclared|has no member|incomplete type|storage size|expected|implicit|No such file|dereferenc|invalid (use|application)/ then 'left_out'
           when /undefined reference/ then 'undefined_link'
           when /multiple definition/ then 'multiple_link'
           when /The real header defines/ then 'guarded_stop'
           else out =~ /^FAILED:\s+[1-9]/ ? 'test_failed' : 'other'
           end
    [kind, text.to_s.strip.gsub(%r{(/\S+/)+}, '').slice(0, 220)]
  end

  # Differences between two builds that both pass
  def self.differences(a, b)
    out = []
    out << "tests #{a[:tested]} -> #{b[:tested]}" if a[:tested] != b[:tested]
    (a[:objects].keys | b[:objects].keys).each do |o|
      next if a[:objects][o] == b[:objects][o]
      out << (a[:objects][o].nil? ? "object added #{o}" : b[:objects][o].nil? ? "object gone #{o}" : "object differs #{o}")
    end
    (a[:reads].keys | b[:reads].keys).each do |o|
      x, y = a[:reads][o] || [], b[:reads][o] || []
      out << "#{o} reads +#{(y - x).inspect} -#{(x - y).inspect}" if x != y
    end
    out
  end

  # Holds the prints of a traced build against the prediction. Returns what is wrong.
  def self.trace_faults(output, checks)
    wrong = []
    parts = output.split(/^BEG /)[1..].to_h { |s| [s.lines.first.strip, s] }
    checks.each do |c|
      next if c[:ran].nil?
      text = parts[c[:name]] or (wrong << "#{c[:name]} never ran"; next)
      ran  = text.scan(/^RAN (\S+)/).flatten
      wrong << "#{c[:name]} ran #{ran.sort.inspect}, not #{c[:ran].sort.inspect}" if ran.sort != c[:ran].sort
      real = ran.map { |r| r.split(':').last } & c[:mocks]
      wrong << "#{c[:name]} ran the real #{real.inspect}, which is mocked there" if (real - c[:ran].map { |r| r.split(':').last }).any?
      next unless c[:poked]
      test = text[/^TST #{Regexp.escape(c[:poked])} (\S+)/, 1]
      seen = text.scan(/^ADR #{Regexp.escape(c[:poked])} (\S+)/).flatten.uniq
      good = c[:many] ? seen.include?(test) : seen == [test]
      wrong << "#{c[:name]}: the test has #{c[:poked]} at #{test}, the code at #{seen.inspect}" unless good
    end
    wrong
  end

  def self.save(dir, name, project, files, extra)
    FileUtils.mkdir_p(dir)
    tree = files.to_h { |f, t| [f, t] }
    settings = YAML.load(YAML.dump(project), permitted_classes: [Symbol])
    File.write("#{dir}/#{name}.yml", YAML.dump({ 'note' => extra, 'project' => settings, 'tree' => tree }))
  end

  def self.one(bench, seed, index, out, direct: false)
    row = { seed: seed, index: index }
    project = begin
      Project.new(seed, index, "#{bench.app}_plain", direct: direct)
    rescue Reject
      return row.merge(class: 'none')
    end
    files = project.files
    row[:traits] = project.traits.to_a.sort; row[:mods] = project.mods.size
    m = bench.build(files, project.settings, 'master')
    b = bench.build(files, project.settings, 'branch')
    row[:master] = m[:ok] ? 'ok' : why(m[:out]); row[:branch] = b[:ok] ? 'ok' : why(b[:out])
    row[:tests] = [m[:tested], b[:tested]]; row[:second] = b[:second]
    row[:notes] = (b[:out].lines.grep(/NOTICE:|WARNING:|warning:/) - m[:out].lines.grep(/NOTICE:|WARNING:|warning:/)).map(&:strip).uniq.first(4)
    tried = b[:second].select { |o| b[:objects].key?(o) }
    row[:class] =
      if m[:ok] && !b[:ok] then 'STOPS'
      elsif m[:ok] then (row[:diff] = differences(m, b)).any? ? 'DIFFERS' : 'same'
      elsif b[:ok] then 'fixed'
      # The branch builds and links what master doesn't, and a test then sees another value than the plain reading
      elsif row[:branch].first == 'test_failed' && row[:master].first != 'test_failed' then 'WRONG_VALUE'
      else 'both_fail'
      end
    row[:used_second] = tried.any?
    if row[:class] == 'WRONG_VALUE'
      row[:seen] = b[:out].scan(/Expected -?\d+ Was -?\d+/).uniq
      # Whether master wrote the same side of every #if into its generated headers, though it didn't get to use it
      row[:widths_as_master] = b[:widths].all? { |f, (one, two)| m[:widths][f] && one == m[:widths][f][0] && (two.empty? || two == one) }
      row[:widths] = [m[:widths], b[:widths]] unless row[:widths_as_master]
    end
    # The excluded copy of a module must reach no compile
    row[:decoy] = true if (m[:reads].values + b[:reads].values).flatten.any? { |f| project.decoys.key?(f) }
    if b[:ok] || row[:class] == 'WRONG_VALUE'
      # Every build of the branch is traced where it says something new
      if row[:class] != 'same' || row[:used_second] || index % 10 == 0
        t = bench.build(project.files(trace: true), project.settings, 'branch')
        row[:trace] = t[:ok] || row[:class] == 'WRONG_VALUE' ? trace_faults(bench.tests_output, project.checks) : ["traced build: #{why(t[:out])}"]
        row[:traced] = project.checks.size
        row[:trace_second] = t[:second].sort == b[:second].sort
      end
    end
    name = "s#{seed}_#{index}"
    if %w[STOPS DIFFERS WRONG_VALUE].include?(row[:class]) || row[:trace]&.any? || row[:decoy] || (row[:class] == 'both_fail' && Array(row[:branch]).first == 'test_failed')
      save("#{out}/found", name, project.settings, files, "#{row[:class]}: master #{row[:master]}, branch #{row[:branch]} #{row[:diff]} #{row[:trace]}")
      File.write("#{out}/found/#{name}.master.txt", m[:out]); File.write("#{out}/found/#{name}.branch.txt", b[:out])
    end
    row
  end
end

if $PROGRAM_NAME == __FILE__
  opts = { jobs: 4, from: 1, count: 40, cc: 'gcc13', seed: 1 }
  OptionParser.new do |o|
    o.on('--master X') { |v| opts[:master] = File.expand_path(v) }
    o.on('--branch X') { |v| opts[:branch] = File.expand_path(v) }
    o.on('--seed N', Integer) { |v| opts[:seed] = v }
    o.on('--from N', Integer) { |v| opts[:from] = v }
    o.on('--count N', Integer) { |v| opts[:count] = v }
    o.on('--cc X') { |v| opts[:cc] = v }
    o.on('-j N', Integer) { |v| opts[:jobs] = v }
    o.on('--direct') { opts[:direct] = true }
    o.on('-o X') { |v| opts[:out] = File.expand_path(v) }
  end.parse!
  FileUtils.mkdir_p(opts[:out])
  todo = (opts[:from]...(opts[:from] + opts[:count])).to_a
  start = Time.now
  # Workers share a pipe of indexes, so a slow project holds up nobody
  rd, wr = IO.pipe; todo.each { |i| wr.puts i.to_s.rjust(9) }; wr.close
  pids = Array.new(opts[:jobs]) do |w|
    fork do
      bench = Campaign::Bench.new("#{opts[:out]}/work#{w}", { 'master' => opts[:master], 'branch' => opts[:branch] }, ENV.fetch('TRIAL_SHIMS'), opts[:cc])
      while (line = rd.sysread(10) rescue nil)
        row = begin
          Timeout.timeout(120) { Campaign.one(bench, opts[:seed], line.to_i, opts[:out], direct: opts[:direct]) }
        rescue StandardError => e
          { seed: opts[:seed], index: line.to_i, class: 'not_run', error: "#{e.class} #{e.message[0, 200]} #{e.backtrace.first}" }
        end
        row[:cc] = opts[:cc]
        File.open("#{opts[:out]}/results.jsonl", 'a') { |f| f.flock(File::LOCK_EX); f.puts JSON.generate(row) }
      end
      FileUtils.rm_rf("#{opts[:out]}/work#{w}")
      exit!(0)
    end
  end
  pids.each { |p| Process.wait(p) }
  rows = File.readlines("#{opts[:out]}/results.jsonl").map { |l| JSON.parse(l) }.select { |r| r['seed'] == opts[:seed] && todo.include?(r['index']) }
  puts "seed #{opts[:seed]} #{opts[:cc]}: #{rows.map { |r| r['class'] }.tally} in #{(Time.now - start).round}s"
end
