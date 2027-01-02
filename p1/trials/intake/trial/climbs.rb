# climbs.rb <base tree> <prototype tree> <work dir>   Step 7: `lnk/../x`, with lnk -> real/sub, at each way in, against GCC and Clang.
# A file beside the link holds 1 and the one beside the link's target holds 2. `both`, `beside` and `target` say which exist.
require 'fileutils'; require 'open3'; require 'etc'
base, proto, work = ARGV; Encoding.default_external = 'UTF-8'
WAYS = {
  ':paths ↳ :include'   => { inc: 'lnk/../inc' }, ':paths ↳ :source' => { src: 'lnk/../code' }, ':files ↳ :source' => { files: '+:lnk/../code/u.c' },
  ':paths ↳ :include, glob' => { inc: 'lnk/../inc/**' },
  'TEST_INCLUDE_PATH()' => { directive: 'TEST_INCLUDE_PATH("lnk/../inc")' }, '#include "../lnk/../b.h" in a source' => { include: '../lnk/../b.h' },
}
jobs = Queue.new; rows = {}
WAYS.each_with_index { |(way, how), i| %w[both beside target].each { |which| { base: base, proto: proto }.each { |v, tree|
  d = "#{work}/#{i}_#{which}_#{v}"; FileUtils.rm_rf(d); %w[real/sub test src main].each { |x| FileUtils.mkdir_p("#{d}/#{x}") }; File.symlink('real/sub', "#{d}/lnk")
  { '' => 1, 'real/' => 2 }.each { |at, n| next if (which == 'beside' && n == 2) || (which == 'target' && n == 1)
    FileUtils.mkdir_p(["#{d}/#{at}inc", "#{d}/#{at}code"]); File.write("#{d}/#{at}inc/v.h", "#define VAL #{n}\n"); File.write("#{d}/#{at}code/u.c", "int u(void){return #{n};}\n"); File.write("#{d}/#{at}b.h", "#define VAL #{n}\n") }
  File.write("#{d}/src/u.h", "int u(void);\n")
  source = how[:src] || how[:files] || how[:include]; header = source ? nil : 'v.h'
  File.write("#{d}/src/u.c", "#include \"#{how[:include]}\"\nint u(void){return VAL;}\n") if how[:include]
  File.write("#{d}/test/test_it.c", "#include \"unity.h\"\n#{%(#include "#{header}") if header}\n#{'#include "u.h"' if source}\n#{how[:directive]}\nvoid setUp(void){} void tearDown(void){}\nvoid test_it(void){TEST_ASSERT_EQUAL(0, #{source ? 'u()' : 'VAL'});}\n")
  File.write("#{d}/project.yml", ":project:\n  :build_root: build\n:paths:\n  :test: ['test']\n  :source: ['src'#{", '#{how[:src]}'" if how[:src]}]\n  :include: ['src'#{", '#{how[:inc]}'" if how[:inc]}]\n#{":files:\n  :source: ['#{how[:files]}']\n" if how[:files]}")
  jobs << [[way, which], v, tree, d, how] } } }
run = ->(tree, d) { o, = Open3.capture2e({ 'BUNDLE_GEMFILE' => "#{tree}/Gemfile", 'LC_ALL' => 'C.UTF-8' }, "timeout 100 ruby -rbundler/setup #{tree}/bin/ceedling test:all", chdir: d); o.scrub }
said = ->(o) { n = o[/Expected 0 Was (\d)/, 1]; n ? "reads #{n}" : "stops: #{(o[/(?:fatal error|undefined reference).*/] || o[/(?:EXCEPTION|ERROR): (.*)/, 1]).to_s[0, 95]}" }
Array.new(Etc.nprocessors) { Thread.new { while (job = (jobs.pop(true) rescue nil))
  key, v, tree, d, how = job; r = (rows[key] ||= {})
  r[:cc] ||= %w[gcc clang].map { |cc| f = how[:files]&.delete_prefix('+:') || (how[:src] && "#{how[:src]}/u.c") || (how[:include] && 'src/../lnk/../b.h') || 'lnk/../inc/v.h'
    o, = Open3.capture2e("#{cc} -E -dM '#{f}' | grep -w VAL; #{cc} -E -P '#{f}'", chdir: d); o[/^#define VAL \d|return \d/]&.then { |x| "reads #{x[-1]}" } || (o =~ /No such|no such/ ? 'no such file' : o[0, 60]) }.uniq.join(' / ')
  first = run.(tree, d); second = run.(tree, d)
  r[v] = said.(first) + (first =~ /Was/ && second =~ /^Compiling/ ? ', run 2 compiles again' : '')
  if first =~ /Expected 0 Was/  # change the file that was read; the next run must see it
    sleep 1.1; n = first[/Was (\d)/, 1]; at = n == '2' ? 'real/' : ''
    %w[inc/v.h code/u.c b.h].each { |f| p = "#{d}/#{at}#{f}"; File.write(p, File.read(p).sub(n, '5')) if File.exist?(p) }
    r[v] += ', misses a change' unless run.(tree, d) =~ /Was 5/
  end
end } }.each(&:join)
puts '| Way in | Exists | GCC and Clang | Before | After |', "|#{' --- |' * 5}"
rows.sort_by { |(w, x), _| [WAYS.keys.index(w), x] }.each { |(w, x), r| puts "| #{w} | #{x} | #{r[:cc].gsub(/ \/ .*/) { |t| t }} | #{r[:base]} | #{r[:proto]} |" }
