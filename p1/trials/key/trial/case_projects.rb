# trial/case_projects.rb <folding dir or -> <case-keeping dir or -> <before tree> <after tree> [project...]
# Step 2. Each project is built twice by each tree, in a new directory below each dir given.
require 'tmpdir'; require 'fileutils'; require 'open3'; require 'etc'
fold, keep, before, after, *only = ARGV
TREES = { 'before' => File.expand_path(before), 'after' => File.expand_path(after) }
ROOTS = { 'folds' => fold, 'keeps' => keep }.reject { |_, d| d == '-' }
T = "#include \"unity.h\"\nvoid setUp(void){}\nvoid tearDown(void){}\n"
def yml(paths: nil, files: '', extra: '', mocks: false, pre: 'none', partials: false, root: 'build')
  paths ||= "  :test: ['test/**']\n  :source: ['src/**']\n  :include: ['src/**']\n"
  ":project:\n  :build_root: #{root}\n  :use_mocks: #{mocks}\n  :use_test_preprocessor: :#{pre}\n  :use_partials: #{partials}\n  :release_build: TRUE\n:release_build:\n  :output: app.out\n:extension:\n  :executable: .out\n:cmock:\n  :mock_prefix: mock_\n:paths:\n#{paths}#{files}#{extra}"
end
UART = { 'src/uart.h' => "int uart(void);\n", 'src/uart.c' => "#include \"uart.h\"\nint uart(void){ return 1; }\n", 'src/main.c' => "int main(void){ return 0; }\n", 'test/test_uart.c' => "#{T}#include \"uart.h\"\nvoid test_it(void){ TEST_ASSERT_EQUAL(1, uart()); }\n" }
USES = { 'src/app.h' => "int app(void);\n", 'src/app.c' => "#include \"app.h\"\n#include \"uart.h\"\nint app(void){ return uart(); }\n" }
P = {
  # two root entries that differ in case alone
  'twin_roots'   => [UART.merge('project.yml' => yml(paths: "  :test: ['test/**']\n  :source: ['src/**', 'SRC/**']\n  :include: ['src/**', 'Src/**']\n")), %w[test:all release]],
  # two :files entries that differ in case alone
  'twin_files'   => [UART.merge('extra/more.c' => "int more(void){ return 2; }\n", 'project.yml' => yml(files: ":files:\n  :source: ['extra/more.c', 'extra/MORE.c']\n")), %w[test:all release]],
  # a subtraction in another case
  'minus'        => [UART.merge('src/bad.c' => "#error not this one\n", 'project.yml' => yml(files: ":files:\n  :source: ['-:src/BAD.c']\n")), %w[test:all release]],
  'minus_dir'    => [UART.merge('src/old/bad.c' => "#error not this one\n", 'project.yml' => yml(paths: "  :test: ['test/**']\n  :source: ['src/**', '-:src/Old']\n  :include: ['src/**']\n")), %w[test:all release]],
  # an include in another case, in the test and in a source
  'include'      => [UART.merge('test/test_uart.c' => "#{T}#include \"Uart.h\"\nvoid test_it(void){ TEST_ASSERT_EQUAL(1, uart()); }\n", 'project.yml' => yml), %w[test:all release]],
  'include_pre'  => [UART.merge('test/test_uart.c' => "#{T}#include \"Uart.h\"\nvoid test_it(void){ TEST_ASSERT_EQUAL(1, uart()); }\n", 'project.yml' => yml(pre: 'all')), %w[test:all]],
  'task_name'    => [UART.merge('project.yml' => yml), %w[test:Test_Uart test:UART]],
  'source_dir'   => [UART.merge('test/test_uart.c' => "#{T}#include \"uart.h\"\nTEST_SOURCE_FILE(\"more.C\")\nint more(void);\nvoid test_it(void){ TEST_ASSERT_EQUAL(3, uart()+more()); }\n", 'src/More.c' => "int more(void){ return 2; }\n", 'project.yml' => yml), %w[test:all]],
  # mocks: the mock's name, or the mocked header, in another case
  'mock_include' => [UART.merge(USES).merge('test/test_uart.c' => "#{T}#include \"app.h\"\n#include \"mock_Uart.h\"\nvoid test_it(void){ uart_ExpectAndReturn(4); TEST_ASSERT_EQUAL(4, app()); }\n", 'project.yml' => yml(mocks: true)), %w[test:all]],
  # two tests mock one header under two spellings
  'mock_twins'   => [UART.merge(USES).merge('test/test_uart.c' => "#{T}#include \"app.h\"\n#include \"mock_Uart.h\"\n#include \"mock_uart.h\"\nvoid test_it(void){ uart_ExpectAndReturn(4); TEST_ASSERT_EQUAL(4, app()); }\n", 'project.yml' => yml(mocks: true)), %w[test:all]],
  'partial'      => [{ 'src/uart.h' => "int uart(void);\n", 'src/uart.c' => "#include \"uart.h\"\nstatic int half(void){ return 1; }\nint uart(void){ return half(); }\n", 'src/main.c' => "int main(void){ return 0; }\n",
                       'test/test_uart.c' => "#{T}#include \"ceedling.h\"\n#include TEST_PARTIAL_ALL_MODULE(Uart)\nvoid test_it(void){ TEST_ASSERT_EQUAL(1, half()); }\n", 'project.yml' => yml(partials: true, pre: 'all')}, %w[test:all]],
  'build_root'   => [UART.merge('project.yml' => yml(paths: "  :test: ['test/**']\n  :source: ['./**', '-:test/**']\n  :include: ['src/**']\n", root: 'Build')), %w[test:all test:all]],
  'test_in_src'  => [UART.merge('project.yml' => yml(paths: "  :test: ['Src/t/**']\n  :source: ['src/**']\n  :include: ['src/**']\n"), 'src/t/test_uart.c' => "#{T}#include \"uart.h\"\nvoid test_it(void){ TEST_ASSERT_EQUAL(1, uart()); }\n"), %w[test:all release]]
}
# Case twins in one directory. Linux only, where both must stay in use.
TWINS = {
  'twins' => [{ 'src/foo.h' => "#define LOW 1\nint low(void);\n", 'src/Foo.h' => "#define HIGH 2\nint high(void);\n", 'src/foo.c' => "#include \"foo.h\"\nint low(void){ return LOW; }\n", 'src/Foo.c' => "#include \"Foo.h\"\nint high(void){ return HIGH; }\n",
                'src/main.c' => "int low(void); int high(void);\nint main(void){ return low() + high() - 3; }\n", 'test/test_foo.c' => "#{T}#include \"foo.h\"\n#include \"Foo.h\"\nvoid test_it(void){ TEST_ASSERT_EQUAL(3, low()+high()); TEST_ASSERT_EQUAL(3, LOW+HIGH); }\n",
                'test/Test_foo.c' => "#{T}#include \"Foo.h\"\nvoid test_it(void){ TEST_ASSERT_EQUAL(2, high()); }\n", 'project.yml' => yml(pre: 'all', files: ":files:\n  :test: ['test/Test_foo.c']\n") }, %w[test:all release]],
  'twin_mocks' => [{ 'src/foo.h' => "int low(void);\n", 'src/Foo.h' => "int high(void);\n", 'src/main.c' => "int main(void){ return 0; }\n", 'src/sum.h' => "int sum(void);\n", 'src/sum.c' => "#include \"sum.h\"\n#include \"foo.h\"\n#include \"Foo.h\"\nint sum(void){ return low()+high(); }\n",
                     'test/test_sum.c' => "#{T}#include \"sum.h\"\n#include \"mock_foo.h\"\n#include \"mock_Foo.h\"\nvoid test_it(void){ low_ExpectAndReturn(1); high_ExpectAndReturn(5); TEST_ASSERT_EQUAL(6, sum()); }\n", 'project.yml' => yml(mocks: true) }, %w[test:all]],
  'twin_dirs' => [{ 'src/A/x.h' => "int big(void);\n", 'src/a/x2.h' => "int little(void);\n", 'src/A/x.c' => "int big(void){ return 1; }\n", 'src/a/x2.c' => "int little(void){ return 2; }\n", 'src/main.c' => "int big(void); int little(void);\nint main(void){ return big() + little() - 3; }\n",
                    'test/test_x.c' => "#{T}#include \"x.h\"\n#include \"x2.h\"\nvoid test_it(void){ TEST_ASSERT_EQUAL(3, big()+little()); }\n", 'project.yml' => yml }, %w[test:all release]]
}
def run(tree, dir, task)
  out, st = Open3.capture2e({ 'BUNDLE_GEMFILE' => "#{tree}/Gemfile" }, 'timeout', '200', 'ruby', '-rbundler/setup', "#{tree}/bin/ceedling", task, chdir: dir, binmode: true)
  out = out.b.force_encoding('UTF-8').scrub
  why = out[/Found no[^\n]*|[^\n]*(?:multiple definition|undefined reference|fatal error|not this one|different capitalization|Ambiguous)[^\n]*|Don't know[^\n]*|ERROR: [^\n]*/]
  "exit #{st.exitstatus}, #{out.scan(/:PASS\b/).size} passed, #{out.scan(/^Compiling(?! (?:unity|cmock))/).size} compiled" + (st.success? || why.nil? ? '' : "<br>`#{why.strip.gsub(dir, '.')[0, 150]}`")
end
jobs = []; out = {}; lock = Mutex.new; q = Queue.new
ROOTS.each { |kind, root| (kind == 'keeps' ? P.merge(TWINS) : P).each { |n, (files, tasks)| next unless only.empty? || only.include?(n); TREES.each_key { |v| jobs << [kind, root, n, files, tasks, v] } } }
jobs.each { |j| q << j }; q.close
Etc.nprocessors.times.map { Thread.new { while (j = q.pop)
  kind, root, n, files, tasks, v = j; dir = Dir.mktmpdir("#{n}_#{v}_", root)
  files.each { |f, t| FileUtils.mkdir_p(File.dirname("#{dir}/#{f}")); File.write("#{dir}/#{f}", t) }
  r = tasks.uniq.map { |t| a = run(TREES[v], dir, t); b = run(TREES[v], dir, t); "#{t}: #{a}" + (b == a ? ', same again' : "; again: #{b}") }.join('<br>')
  r += '<br>sources: ' + Open3.capture2e({ 'BUNDLE_GEMFILE' => "#{TREES[v]}/Gemfile" }, 'ruby', '-rbundler/setup', "#{TREES[v]}/bin/ceedling", 'files:source', chdir: dir).first.scan(/ • (\S+)/).flatten.join(' ')
  lock.synchronize { out[[kind, n, v]] = r }
end } }.each(&:join)
puts '| Disk | Project | Before | After |', '| --- | --- | --- | --- |'
jobs.map { |j| j.values_at(0, 2) }.uniq.each { |k| puts "| #{k.join(' | ')} | #{out[k + ['before']]} | #{out[k + ['after']] == out[k + ['before']] ? 'the same' : out[k + ['after']]} |" }
