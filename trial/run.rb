# Builds trial projects with one or more Ceedling checkouts and compilers, and prints one line per build.
#
#   ruby trial/run.rb -c master=/path/a -c branch=/path/b [--cc gcc13,gcc14,clang] [--std default,c17,c2x,c99p]
#                     [--env K=V] [--order all] [-j JOBS] [-o OUTDIR] trial/projects/NAME.yml ...
#
# A project file holds `tree` (path => text), `project` (merged over BASE), and optional
#   orders    name => list of the test file's #include lines, which replace the line @ORDER@
#   variants  name => settings merged over `project`. The project is built once for each
#   steps     a list of {write: {path: text}}, {touch: path}, {rm: GLOB} and {build: task, with: LABEL, args: [...]}
#   app, task, note
# A step's `with` builds it with that checkout, over the same build directory. A *.sh file is executable.
# Each compiler is a directory on PATH that holds it as `gcc` (TRIAL_SHIMS/<name>/gcc).
# `--std c99p` adds -pedantic-errors to -std=c99.
# Each line shows the build, its exit, tests passed/run, objects compiled, and the first error.
# OUTDIR/results.json holds more: the objects linked, the headers each object read, the generated files and the notices.
require 'yaml'; require 'json'; require 'open3'; require 'fileutils'; require 'tmpdir'; require 'optparse'

opts = { cc: ['gcc13'], std: ['default'], checkouts: {}, env: {}, out: nil, orders: nil, jobs: 4 }
OptionParser.new do |o|
  o.on('-c X') { |v| k, d = v.split('=', 2); opts[:checkouts][k] = File.expand_path(d) }
  o.on('--cc X') { |v| opts[:cc] = v.split(',') }
  o.on('--std X') { |v| opts[:std] = v.split(',') }
  o.on('--env X') { |v| k, d = v.split('=', 2); opts[:env][k] = d }
  o.on('--order X') { |v| opts[:orders] = v.split(',') }
  o.on('-j X') { |v| opts[:jobs] = v.to_i }
  o.on('-o X') { |v| opts[:out] = File.expand_path(v) }
end.parse!
SHIMS = ENV.fetch('TRIAL_SHIMS')
OUT   = opts[:out] || Dir.mktmpdir('trial')

def merge(a, b)
  a.merge(b) { |_, x, y| x.is_a?(Hash) && y.is_a?(Hash) ? merge(x, y) : y }
end

def base(which)
  { project: { which_ceedling: which, build_root: 'build', use_mocks: true, use_partials: true, use_backtrace: :none,
               use_test_preprocessor: :all, test_threads: 2, compile_threads: 2 },
    paths: { test: ['test/**'], source: ['src/**'], include: ['src/**'] },
    cmock: { mock_prefix: 'mock_' }, plugins: { enabled: ['report_tests_pretty_stdout'] } }
end

def symbolize(v)
  return v.to_h { |k, x| [k.to_s.delete_prefix(':').to_sym, symbolize(x)] } if v.is_a?(Hash)
  return v.map { |x| symbolize(x) } if v.is_a?(Array)
  return v.is_a?(String) && v.start_with?(':') ? v[1..].to_sym : v
end

def put(dir, path, text)
  full = File.join(dir, path); FileUtils.mkdir_p(File.dirname(full)); File.write(full, text)
  File.chmod(0o755, full) if path.end_with?('.sh')
end

jobs = []
ARGV.each do |file|
  spec = YAML.load(File.read(file), permitted_classes: [Symbol], aliases: true)
  orders = spec['orders'] || { '-' => nil }
  orders = orders.slice(*opts[:orders]) if opts[:orders] && spec['orders']
  if spec['variants']
    orders = spec['variants'].keys.to_h { |v| [v, nil] }
    orders = orders.slice(*opts[:orders]) if opts[:orders]
  end
  orders.each { |oname, lines| opts[:cc].each { |cc| opts[:std].each { |std| opts[:checkouts].each { |label, dir|
    jobs << [File.basename(file, '.yml'), spec, oname, lines, cc, std, label, dir] } } } }
end

results = Array.new(jobs.size)
queue = Queue.new; jobs.each_with_index { |j, i| queue << [j, i] }; opts[:jobs].times { queue << nil }
Array.new(opts[:jobs]) do
  Thread.new do
    while (item = queue.pop)
      begin
      (name, spec, oname, lines, cc, std, label, dir), i = item
      tag  = [name, oname, cc, std, label].join('.')
      work = File.join(OUT, tag); FileUtils.rm_rf(work); FileUtils.mkdir_p(work)
      app  = File.join(work, spec['app'] || 'app')
      sub  = ->(t) { t.gsub('@ORDER@', (lines || []).join("\n")).gsub('%{app}', app) }
      spec['tree'].each { |p, t| put(app, p, sub.(t)) }
      yml = merge(base(dir), symbolize(spec['project'] || {}))
      yml = merge(yml, symbolize(spec['variants'][oname] || {})) if spec['variants']
      if std != 'default'
        flags = Array(yml.dig(:flags, :test, :compile)) + ["-std=#{std.delete_suffix( 'p' )}"] + (std.end_with?( 'p' ) ? ['-pedantic-errors'] : [])
        yml = merge(yml, { flags: { test: { compile: flags } } })
      end
      put(app, 'project.yml', YAML.dump(yml).gsub('%{app}', app))
      env = { 'PATH' => "#{SHIMS}/#{cc}:#{ENV['PATH']}", 'CEEDLING_DECORATORS' => '0' }.merge(opts[:env])
      builds = []
      (spec['steps'] || [{ 'build' => spec['task'] || 'test:all' }]).each do |step|
        (step['write'] || {}).each { |p, t| put(app, p, sub.(t)) }
        Array(step['touch']).each { |p| t = Time.now + 5; File.write(File.join(app, p), File.read(File.join(app, p)) + "\n"); File.utime(t, t, File.join(app, p)) }
        Array(step['rm']).each { |p| Dir.glob(File.join(app, p)).each { |f| FileUtils.rm_rf(f) } }
        next unless step['build']
        # `with: master` builds this step with that checkout, for an upgrade over its build directory
        dir_now = step['with'] ? opts[:checkouts].fetch(step['with'] == 'master' ? 'master' : (opts[:checkouts].keys - ['master']).first) : dir
        put(app, 'project.yml', YAML.dump(merge(yml, project: { which_ceedling: dir_now })).gsub('%{app}', app)) if step['with'] or builds.any?
        out, st = Open3.capture2e(env, 'ruby', File.join(dir_now, 'bin/ceedling'), *Array(step['args']), *step['build'].split, chdir: app)
        out = out.dup.force_encoding('UTF-8').scrub
        File.write(File.join(work, "log#{builds.size + 1}.txt"), out)
        num  = ->(k) { out[/^#{k}:\s+(\d+)/, 1] }
        errs = out.lines.grep(/error:|ERROR:|undefined reference|multiple definition/).map(&:strip)
        objs = Dir.glob(File.join(app, 'build/test/out/**/*.o')).map { |f| f.sub("#{app}/build/test/out/", '') }.sort
        files = Dir.glob(File.join(app, 'build/test/{mocks,partials,preprocess,runners}/**/*')).select { |f| File.file?(f) }.map { |f| f.sub("#{app}/", '') }.sort
        # The project headers each object read, by its .d file
        reads = Dir.glob(File.join(app, 'build/test/**/*.d')).to_h { |f| [f.sub("#{app}/", ''), File.read(f).scan(/\S+\.h\b/).reject { |h| h.start_with?('/usr', dir) }.map { |h| h.sub("#{app}/", '') }.uniq.sort] }
        ran   = Dir.glob(File.join(app, 'build/test/out/**/*.o')).to_h { |f| [f.sub("#{app}/", ''), File.mtime(f).to_f] }
        redone = ran.count { |f, t| @seen&.dig(tag, f) != t }; (@seen ||= {})[tag] = ran
        notes = out.lines.grep(/NOTICE:|WARNING:|warning:/).map(&:strip)
        builds << { exit: st.exitstatus, tests: "#{num.('PASSED') || '-'}/#{num.('TESTED') || '-'}", errors: errs, objects: objs, files: files, notes: notes, reads: reads, compiled: redone }
      end
      results[i] = { tag: tag, name: name, order: oname, cc: cc, std: std, checkout: label, builds: builds }
      rescue StandardError => e
        warn "NOT RUN #{item.first.first} #{item.first[6]}: #{e.class} #{e.message}"
      end
    end
  end
end.each(&:join)

results.compact!
results.each do |r|
  r[:builds].each_with_index do |b, n|
    puts format('%-30s %-14s %-6s %-7s %-7s b%d  %-5s %-6s %3d %s', r[:name], r[:order], r[:cc], r[:std], r[:checkout], n + 1,
                b[:exit].zero? ? 'pass' : 'FAIL', b[:tests], b[:compiled], b[:errors].first.to_s.gsub(%r{\S*/}, '')[0, 130])
  end
end
File.write(File.join(OUT, 'results.json'), JSON.pretty_generate(results))
warn "out: #{OUT}"
