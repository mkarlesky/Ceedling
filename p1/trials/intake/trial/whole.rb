# whole.rb <work dir> <label=tree[=key]>...   Step 14: whole commands. 5,000 sources listed, and a 60-module test build that has nothing to do.
require 'fileutils'; require 'open3'
work, *versions = ARGV; rows = {}
yml = ":project:\n  :build_root: build\n:paths:\n  :test: ['test/**']\n  :source: ['src/**']\n  :include: ['src/**']\n"
a = "#{work}/many"; 5000.times { |i| d = "#{a}/src/m#{i / 50}"; FileUtils.mkdir_p(d); File.write("#{d}/f#{i}.c", '') }; FileUtils.mkdir_p("#{a}/test"); File.write("#{a}/project.yml", yml)
b = "#{work}/build60"; FileUtils.mkdir_p("#{b}/test"); File.write("#{b}/project.yml", yml)
60.times { |i| d = "#{b}/src/m#{i}"; FileUtils.mkdir_p(d); File.write("#{d}/u#{i}.h", "int u#{i}(void);\n"); File.write("#{d}/u#{i}.c", "#include \"u#{i}.h\"\nint u#{i}(void){return #{i};}\n")
  File.write("#{b}/test/test_u#{i}.c", "#include \"unity.h\"\n#include \"u#{i}.h\"\nvoid setUp(void){} void tearDown(void){}\nvoid test_it(void){TEST_ASSERT_EQUAL(#{i}, u#{i}());}\n") }
run = ->(tree, key, dir, *args) { t = Process.clock_gettime(Process::CLOCK_MONOTONIC); o, s = Open3.capture2e({ 'BUNDLE_GEMFILE' => "#{tree}/Gemfile", 'PATHREF_KEY' => key, 'LC_ALL' => 'C.UTF-8' }, 'ruby', '-rbundler/setup', "#{tree}/bin/ceedling", *args, chdir: dir); abort(o[-1500..]) unless s.success?; Process.clock_gettime(Process::CLOCK_MONOTONIC) - t }
puts "| Version | `files:source`, 5,000 files | `test:all`, 60 tests, first | again, nothing to do |", '| --- | --- | --- | --- |'
versions.each { |v| label, tree, key = v.split('='); FileUtils.rm_rf("#{b}/build"); list = Array.new(3) { run.(tree, key, a, 'files:source') }.min; first = run.(tree, key, b, 'test:all'); again = Array.new(3) { run.(tree, key, b, 'test:all') }.min
  puts format('| %s | %.2f s | %.1f s | %.2f s |', label, list, first, again) }
