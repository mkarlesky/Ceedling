# case.rb <base tree> <prototype tree> <case-keeping dir> <folding dir>   Step 5, on a real folding file system and on Linux.
require 'fileutils'; require 'open3'; require 'etc'
base, proto, keep, fold = ARGV; Encoding.default_external = 'UTF-8'
U = "#include \"unity.h\"\n%s\nvoid setUp(void){} void tearDown(void){}\n"
T = ->(inc, body) { format(U, inc) + "void test_it(void){#{body}}\n" }
ONE = { 'src/uart.h' => "#ifndef UART_H\n#define UART_H\nint uart(void);\n#endif\n", 'src/uart.c' => "#include \"uart.h\"\nint uart(void){return 1;}\n" }
OK = 'TEST_ASSERT_EQUAL(1,uart());'
CASES = {
  'control' => [ONE.merge('test/test_uart.c' => T.('#include "uart.h"', OK)), {}],
  '`#include "Uart.h"` for `uart.h`, in a test' => [ONE.merge('test/test_uart.c' => T.('#include "Uart.h"', OK)), {}],
  '`#include "Uart.h"` for `uart.h`, in a source' => [ONE.merge('test/test_uart.c' => T.('#include "uart.h"', OK), 'src/uart.c' => "#include \"Uart.h\"\nint uart(void){return 1;}\n"), {}],
  'test file `test_UART.c` for `uart.c`' => [ONE.merge('test/test_UART.c' => T.('#include "uart.h"', OK)), {}],
  "`:source: ['src/**', 'SRC/**']`" => [ONE.merge('test/test_uart.c' => T.('#include "uart.h"', OK)), { source: %w[src/** SRC/**] }],
  "`:files` ↳ `:source: ['-:SRC/Old.c']`" => [ONE.merge('test/test_uart.c' => T.('#include "uart.h"', OK), 'src/old.c' => "int main(void){return 0;}\n"), { files: '-:SRC/Old.c', release: true }],
  'task `test:Test_Uart`' => [ONE.merge('test/test_uart.c' => T.('#include "uart.h"', OK)), { task: 'test:Test_Uart' }],
  '`#include "mock_Drv.h"` for `drv.h`' => [{ 'src/drv.h' => "int drv(void);\n", 'src/uart.h' => "int uart(void);\n", 'src/uart.c' => "#include \"uart.h\"\n#include \"drv.h\"\nint uart(void){return drv();}\n", 'test/test_uart.c' => T.("#include \"uart.h\"\n#include \"mock_Drv.h\"", "drv_ExpectAndReturn(1);#{OK}") }, {}],
  '`#include "mock_drv.h"` and `"mock_Drv.h"`' => [{ 'src/drv.h' => "int drv(void);\n", 'src/uart.h' => "int uart(void);\n", 'src/uart.c' => "#include \"uart.h\"\n#include \"drv.h\"\nint uart(void){return drv();}\n", 'test/test_uart.c' => T.("#include \"uart.h\"\n#include \"mock_drv.h\"\n#include \"mock_Drv.h\"", "drv_ExpectAndReturn(1);#{OK}") }, {}],
  '`TEST_PARTIAL_PUBLIC_MODULE(Uart)` for `uart.c`' => [ONE.merge('test/test_uart.c' => T.("#include \"ceedling.h\"\n#include TEST_PARTIAL_PUBLIC_MODULE(Uart)", OK)), { partials: true }],
  '`TEST_SOURCE_FILE("SRC/Uart.c")`' => [ONE.merge('test/test_it.c' => T.("int uart(void);\nTEST_SOURCE_FILE(\"SRC/Uart.c\")", OK)), {}],
  '`TEST_INCLUDE_PATH("INC")` beside `inc` in the configuration' => [ONE.merge('inc/extra.h' => "#define X 1\n", 'test/test_uart.c' => T.("#include \"uart.h\"\n#include \"extra.h\"\nTEST_INCLUDE_PATH(\"INC\")", OK)), { include: 'inc' }],
  '`src/Foo.h` and `src/foo.h`, both used' => [ONE.merge('src/Foo.h' => "#define BIG 1\n", 'src/foo.h' => "#define SMALL 1\n", 'test/test_uart.c' => T.("#include \"uart.h\"\n#include \"Foo.h\"\n#include \"foo.h\"", 'TEST_ASSERT_EQUAL(BIG, SMALL);')), { twins: true }],
  '`src/Uart.c` and `src/uart.c`, each tested' => [{ 'src/Uart.h' => "int big(void);\n", 'src/Uart.c' => "#include \"Uart.h\"\nint big(void){return 1;}\n", 'src/uart.h' => "int uart(void);\n", 'src/uart.c' => "#include \"uart.h\"\nint uart(void){return 1;}\n", 'test/test_uart.c' => T.('#include "uart.h"', OK), 'test/test_Uart.c' => T.('#include "Uart.h"', 'TEST_ASSERT_EQUAL(1,big());') }, { twins: true }],
}
jobs = Queue.new; rows = {}
CASES.each_with_index { |(name, (files, o)), i| { keep: keep, fold: fold }.each { |fs, root| next if o[:twins] && fs == :fold
  { base: base, proto: proto }.each { |v, tree| d = "#{root}/#{i}_#{v}"; FileUtils.rm_rf(d)
    files.each { |f, text| FileUtils.mkdir_p(File.dirname("#{d}/#{f}")); File.write("#{d}/#{f}", text) }
    FileUtils.mkdir_p("#{d}/SRC") if o[:source] && fs == :keep
    File.write("#{d}/project.yml", ":project:\n  :build_root: build\n  :use_mocks: true\n  :use_partials: #{!!o[:partials]}\n  :use_test_preprocessor: :all\n:cmock:\n  :mock_prefix: mock_\n:paths:\n  :test: ['test']\n  :source: [#{(o[:source] || ['src/**']).map(&:inspect).join(', ')}]\n  :include: [#{[*o[:include], 'src/**'].map(&:inspect).join(', ')}]\n#{":files:\n  :source: ['#{o[:files]}']\n" if o[:files]}")
    jobs << [[name, fs], v, tree, d, o] } } }
Array.new(Etc.nprocessors) { Thread.new { while (job = (jobs.pop(true) rescue nil))
  key, v, tree, d, o = job
  run = -> { x, = Open3.capture2e({ 'BUNDLE_GEMFILE' => "#{tree}/Gemfile", 'LC_ALL' => 'C.UTF-8' }, "timeout 100 ruby -rbundler/setup #{tree}/bin/ceedling #{o[:task] || 'test:all'} files:source", chdir: d); x.scrub }
  out = run.(); again = run.(); sources = out[/Source files:\n((?: •.*\n)*)/, 1].to_s.lines.map { |l| l[3..].strip }.sort
  text = (n = out.scan(/:PASS/).size) > 0 ? "#{n} pass" : "stops: #{(out[/undefined reference.*|fatal error.*|.*redefin.*|multiple def[^;]*/] || out[/(?:EXCEPTION|ERROR): (.*)/, 1]).to_s.gsub("#{d}/", '')[0, 120]}"
  text += ", sources #{sources.join(' ')}" if o[:source] || o[:files] || o[:twins]
  text += ', run 2 compiles again' if n > 0 && again =~ /^Compiling/
  (rows[key] ||= {})[v] = text
end } }.each(&:join)
puts '| Project | File system | Before | After |', "|#{' --- |' * 4}"
rows.sort_by { |(n, f), _| [CASES.keys.index(n), f] }.each { |(n, f), r| puts "| #{n} | #{f == :fold ? 'folds' : 'keeps'} | #{r[:base]} | #{r[:proto]} |" }
