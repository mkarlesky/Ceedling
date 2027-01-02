# trial/odd_names.rb <before tree> <after tree> [name...]
# Step 4, whole builds. One project for each odd header name, compiler and preprocessor setting, built on both
# trees: run 1, run 2 with nothing changed, run 3 after an edit to the header that must fail the test.
# A cell gives the exit codes of the three runs, then the files compiled in runs 2 and 3.
require 'tmpdir'; require 'fileutils'; require 'open3'; require 'etc'
TREES = { 'before' => File.expand_path(ARGV[0]), 'after' => File.expand_path(ARGV[1]) }
NAMES = { 'plain' => 'plain.h', 'space' => 'a b.h', 'tab' => "a\tb.h", '#' => 'a#b.h', '$' => 'a$b.h', 'bs' => 'a\\b.h', 'quote' => 'a"b.h', '%' => 'a%b.h', 'UTF-8' => 'é.h', 'Latin-1' => "\xE9.h".b,
          'climb dir link' => 'lnk/../a.h', 'climb dir' => 'sub/../a.h', 'climb twin' => 'lnk/../a.h' }
NAMES.select! { |k, _| ARGV[2..].include?(k) } if ARGV.size > 2
ROOT = Dir.mktmpdir
def sh(tree, dir, *args)
  env = { 'BUNDLE_GEMFILE' => "#{tree}/Gemfile" }
  out, st = Open3.capture2e(env, 'timeout', '120', 'ruby', '-rbundler/setup', "#{tree}/bin/ceedling", *args, chdir: dir, binmode: true)
  [st.exitstatus, out]
end
def make(dir, name, cc, pre, twin)
  %w[test src real/sub].each { |d| FileUtils.mkdir_p("#{dir}/#{d}") }
  w = ->(f, t) { File.binwrite("#{dir}/#{f}".b, t) }
  tools = cc == 'clang' ? ":tools_test_compiler:\n  :executable: clang\n:tools_test_linker:\n  :executable: clang\n:tools_test_file_full_preprocessor:\n  :executable: clang\n:tools_test_file_directives_only_preprocessor:\n  :executable: clang\n:tools_test_bare_includes_preprocessor:\n  :executable: clang\n" : ''
  w.('project.yml', ":project:\n  :build_root: build\n  :use_mocks: FALSE\n  :use_test_preprocessor: :#{pre}\n:extension:\n  :executable: .out\n:paths:\n  :test: ['test/**']\n  :source: ['src/**']\n  :include: ['src/**']\n#{tools}")
  at = name
  if name.start_with?('lnk') then File.symlink('../real/sub', "#{dir}/src/lnk"); at = '../real/a.h'; File.write("#{dir}/src/a.h", "#define VAL 7\n") if twin end
  if name.start_with?('sub') then FileUtils.mkdir_p("#{dir}/src/sub"); at = 'a.h' end
  inc = name.include?('"') ? "<#{name}>".b : "\"#{name}\"".b
  w.("src/mod.h", "int mod(void);\n"); w.('src/mod.c', "#include ".b + inc + "\n#include \"mod.h\"\nint mod(void){ return VAL; }\n")
  w.('test/test_mod.c', "#include \"unity.h\"\n#include \"mod.h\"\nvoid setUp(void){}\nvoid tearDown(void){}\nvoid test_mod(void){ TEST_ASSERT_EQUAL(1, mod()); }\n")
  ->(v) { w.("src/".b + at.b, "#define VAL #{v}\n") }
end
jobs = NAMES.keys.product(%w[gcc clang], %w[none all], TREES.keys)
q = Queue.new; jobs.each { |j| q << j }; q.close; res = {}; lock = Mutex.new
Etc.nprocessors.times.map { Thread.new { while (j = q.pop)
  label, cc, pre, v = j; dir = "#{ROOT}/#{j.join('_').gsub(/[^\w]/) { |c| c.ord.to_s }}"
  set = make(dir, NAMES[label], cc, pre, label == 'climb twin'); set.(1)
  runs = [sh(TREES[v], dir, 'test:all'), sh(TREES[v], dir, 'test:all')]; sleep 0.05; set.(2); runs << sh(TREES[v], dir, 'test:all')
  redo_ = runs[1..].map { |r| r[1].b.scan(/^Compiling/n).size }
  lock.synchronize { res[j] = "#{runs.map(&:first).join(',')} · #{redo_.join(',')}"; runs.each_with_index { |r, i| File.binwrite("#{dir}.#{i + 1}.log", r[1]) } }
end } }.each(&:join)
puts "logs in #{ROOT}", '| Name | Compiler | Preprocessor | Before: exits · compiled | After |', "|#{' --- |' * 5}"
NAMES.keys.product(%w[gcc clang], %w[none all]).each { |k| puts "| #{k.join(' | ')} | #{res[k + ['before']]} | #{res[k + ['after']]} |" }
