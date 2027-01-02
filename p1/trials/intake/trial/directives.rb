# directives.rb <base tree> <prototype tree> <work dir>   Step 8: each directive text, built on both versions.
require 'fileutils'; require 'etc'
base, proto, work = ARGV
Encoding.default_external = 'UTF-8'
CASES = {
  'control'           => ['"src/drivers/uart.c"', 'src/drivers/uart.c'],
  '\\\\\\\\'          => ['"src\\\\drivers\\\\uart.c"', 'src/drivers/uart.c'],
  '\\d'               => ['"src\\drivers\\uart.c"', 'src/drivers/uart.c'],
  '\\f'               => ['"src\\files\\part.c"', 'src/files/part.c'],
  '\\"'               => ['"src/say\\"hi\\".c"', 'src/say"hi".c'],
  '\\x41'             => ['"src/uart\\x41.c"', 'src/uartA.c'],
  '\\x41 as a separator' => ['"src\\x41.c"', 'src/x41.c'],
  '\\101'             => ['"src/uart\\101.c"', 'src/uartA.c'],
  '\\101 as a separator' => ['"src\\101.c"', 'src/101.c'],
  '??/'               => ['"src/what??/uart.c"', 'src/what??/uart.c'],
  'adjacent strings'  => ['"src/" "drivers/uart.c"', 'src/drivers/uart.c'],
  'macro argument'    => ['UART_C', 'src/drivers/uart.c'],
  'raw line splice'   => ["\"src/dri\\\nvers/uart.c\"", 'src/drivers/uart.c'],
  'no quotes'         => ['src/drivers/uart.c', 'src/drivers/uart.c'],
  'spaces inside'     => ['"  src/drivers/uart.c  "', 'src/drivers/uart.c'],
  '.\\ ahead'         => ['".\\src\\uart.c"', 'src/uart.c'],
  'inactive #ifdef'   => ["\"src/drivers/uart.c\")\n#ifdef _WIN32\n@(\"src\\drivers\\uart.c\"", 'src/drivers/uart.c', "\n#endif"],
  'in a message'      => ["\"src/drivers/uart.c\")\nconst char *m = \"see @(\\\"src\\\\\\\\x.c\\\"", 'src/drivers/uart.c', '";'],
  'minus entry'       => ["\"src/drivers/uart.c\")\n@(\"-:src\\drivers\\test_it.c\"", 'src/drivers/uart.c'],
}
jobs = Queue.new; rows = {}
CASES.each_with_index do |(name, (text, file, tail)), i|
  %w[TEST_SOURCE_FILE TEST_INCLUDE_PATH].each do |macro|
    %w[none all].each do |pre|
      { base: base, proto: proto }.each do |version, tree|
        dir = "#{work}/#{i}_#{macro[5, 3]}_#{pre}_#{version}"; FileUtils.rm_rf(dir); FileUtils.mkdir_p("#{dir}/test")
        source = macro == 'TEST_SOURCE_FILE'
        shown = text; where = file
        unless source  # the same text, naming a directory
          shown = text.sub('UART_C', 'INC_D').gsub(/\.c\b/, '.d'); where = file.sub(/\.c\z/, '.d')
        end
        body = source ? "int #{"uart"}(void){return 1;}\n" : "#define ONLY 1\n"
        target = source ? "#{dir}/#{where}" : "#{dir}/#{where}/only.h"
        FileUtils.mkdir_p(File.dirname(target)); FileUtils.mkdir_p("#{dir}/src"); File.write(target, body)
        File.write("#{dir}/src/test_it.c", "int spare;\n"); FileUtils.mkdir_p("#{dir}/src/drivers"); File.write("#{dir}/src/drivers/test_it.c", "int spare;\n") rescue nil
        call = "#{macro}(#{shown})#{tail}".gsub('@', macro)
        File.write("#{dir}/test/test_it.c", "#include \"unity.h\"\n#{source ? '' : '#include \"only.h\"'.gsub('\\"', '"')}\n#define UART_C \"src/drivers/uart.c\"\n#define INC_D \"src/drivers/uart.d\"\n" \
          "#{call}\nint uart(void);\nvoid setUp(void){} void tearDown(void){}\nvoid test_it(void){TEST_ASSERT_EQUAL(1, #{source ? 'uart()' : 'ONLY'});}\n")
        FileUtils.mkdir_p("#{dir}/inc")
        File.write("#{dir}/project.yml", ":project:\n  :build_root: build\n  :use_test_preprocessor: :#{pre}\n:paths:\n  :test: ['test']\n  :source: ['src/**']\n  :include: ['inc']\n")
        jobs << [[name, macro, pre], version, tree, dir, call]
      end
    end
  end
end
Array.new(Etc.nprocessors) { Thread.new { while (job = (jobs.pop(true) rescue nil))
  key, version, tree, dir, call = job
  out = `cd #{dir} && BUNDLE_GEMFILE=#{tree}/Gemfile timeout 100 ruby -rbundler/setup #{tree}/bin/ceedling test:all 2>&1`.scrub
  why = out[/EXCEPTION: (.*)/, 1].to_s
  why = out[/undefined reference to .\w+|fatal error: .*/].to_s if why.include?('terminated with')
  (rows[key] ||= { call: call })[version] = out.match?(/:PASS/) ? 'builds' : "stops: #{why.gsub("#{dir}/", '')[0, 150]}"
end } }.each(&:join)
puts '| Text | Directive | Preprocessing | Before | After |', "|#{' --- |' * 5}"
rows.sort_by { |(n, m, p), _| [CASES.keys.index(n), m, p] }.each { |(n, m, p), r| puts "| `#{n}` | #{m} | #{p} | #{r[:base]} | #{r[:proto]} |" }
