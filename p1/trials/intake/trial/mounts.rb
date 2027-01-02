# mounts.rb <base tree> <prototype tree> <case-keeping dir> <folding dir>   Steps 5 and 6, where one file system is mounted inside another. Needs root.
require 'fileutils'; require 'open3'
base, proto, keep, fold = ARGV; $LOAD_PATH.unshift "#{proto}/lib"; require 'ceedling/paths/path_list'
sh = ->(*c) { system(*c) or abort("failed: #{c.join(' ')}") }
U = "#include \"unity.h\"\n%s\nvoid setUp(void){} void tearDown(void){}\nvoid test_it(void){%s}\n"
k = "#{keep}/mounts"; f = "#{fold}/mounts"; store = "#{keep}/mounts_store"; mounts = []
FileUtils.mkdir_p([k, f, store])
bind = ->(from, to) { FileUtils.mkdir_p([from, to]); sh.('mount', '--bind', from, to); mounts << to }
build = ->(tree, d, mode = 'file') { FileUtils.rm_rf(Dir.glob("#{d}/build/*")); o, = Open3.capture2e({ 'BUNDLE_GEMFILE' => "#{tree}/Gemfile", 'PATHREF_KEY' => mode }, "timeout 100 ruby -rbundler/setup #{tree}/bin/ceedling test:all files:source", chdir: d)
  n = o.scrub.scan(/:PASS/).size; "#{n} pass" + (n.zero? ? ": #{(o[/undefined reference.*|fatal error.*|multiple def[^;]*/] || o[/(?:EXCEPTION|ERROR): (.*)/, 1]).to_s.gsub("#{d}/", '')[0, 110]}" : '') + ", sources #{o[/Source files:\n((?: •.*\n)*)/, 1].to_s.lines.map { |l| l[3..].strip }.join(' ')}" }
yml = ":project:\n  :build_root: build\n:paths:\n  :test: ['test']\n  :source: ['src/**']\n  :include: ['src/**']\n"
twins = { 'src/Uart.h' => "int big(void);\n", 'src/Uart.c' => "#include \"Uart.h\"\nint big(void){return 1;}\n", 'src/uart.h' => "int uart(void);\n", 'src/uart.c' => "#include \"uart.h\"\nint uart(void){return 1;}\n",
          'test/test_both.c' => format(U, "#include \"Uart.h\"\n#include \"uart.h\"", 'TEST_ASSERT_EQUAL(uart(), big());') }
begin
  puts '| Project | Before | After |', '| --- | --- | --- |'
  rows = {}
  { b: base, n: proto }.each do |v, tree|
    d = "#{f}/a_#{v}"; %w[src build].each { |x| bind.("#{store}/a_#{v}/#{x}", "#{d}/#{x}") }
    twins.each { |p, t| FileUtils.mkdir_p(File.dirname("#{d}/#{p}")); File.write("#{d}/#{p}", t) }; File.write("#{d}/project.yml", yml)
    (rows['project on a folding system, `src/` and an empty `build/` on a case-keeping one, `Uart.c` and `uart.c`'] ||= []) << build.(tree, d)
    d = "#{k}/c_#{v}"; bind.("#{f}/c_#{v}_src", "#{d}/src"); FileUtils.mkdir_p("#{d}/test"); File.write("#{d}/project.yml", yml.sub("['src/**']", "['src/**', 'src/Drv/**', 'src/drv/**']"))
    FileUtils.mkdir_p("#{d}/src/drv"); File.write("#{d}/src/drv/uart.h", "int uart(void);\n"); File.write("#{d}/src/drv/uart.c", "#include \"uart.h\"\nint uart(void){return 1;}\n"); File.write("#{d}/test/test_uart.c", format(U, '#include "Uart.h"', 'TEST_ASSERT_EQUAL(1,uart());'))
    (rows['project on a case-keeping system, `src/` a folding mount, `src/Drv/**` beside `src/drv/**`, `#include "Uart.h"` for `uart.h`'] ||= []) << build.(tree, d)
  end
  rows.each { |n, (b, a)| puts "| #{n} | #{b} | #{a} |" }
  puts "\n| Question | Answer |", '| --- | --- |'
  say = ->(x) { x ? 'folds' : 'keeps' }
  bind.("#{store}/empty", "#{f}/empty"); PathRef.mode = :file
  puts "| an empty case-keeping mount below a folding directory: the probe says | #{say.(PathRef.folds?("#{f}/empty"))} |"
  puts "| entries in `PathList` for `empty/Foo.o` and `empty/foo.o` | #{PathList.new(["#{f}/empty/Foo.o", "#{f}/empty/foo.o"]).to_a.size} |"
  %w[Foo.o foo.o].each { |n| File.write("#{f}/empty/#{n}", n) }
  puts "| the same after both files are written, in one process | #{PathList.new(["#{f}/empty/Foo.o", "#{f}/empty/foo.o"]).to_a.size} |"
  PathRef.reset; PathRef.mode = :file; puts "| the same in a new process | #{PathList.new(["#{f}/empty/Foo.o", "#{f}/empty/foo.o"]).to_a.size} |"
  %w[A a].each { |n| FileUtils.mkdir_p("#{k}/w"); bind.("#{f}/w#{n.ord}", "#{k}/w/#{n}/m"); File.write("#{k}/w/#{n}/m/x.c", n) }
  two = %w[A a].map { |n| "#{k}/w/#{n}/m/x.c" }
  puts "| `w/A/m/x.c` and `w/a/m/x.c`, two files, each `m` a folding mount: folded whole by the nearest directory | #{two.map { |p| PathRef.folds?(File.dirname(p)) ? p.downcase : p }.uniq.size} key |", "| the same, each segment folded by its own directory | #{two.map { |p| PathRef.key(p) }.uniq.size} keys |"
ensure
  mounts.reverse_each { |m| system('umount', m) }
end
