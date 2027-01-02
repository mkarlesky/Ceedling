# the quick way gives what the long way gives, for odd texts and real files
$:.unshift "#{ARGV[0]}/lib"; require 'ceedling/paths/listed_path'; require 'tmpdir'; require 'benchmark'; require 'fileutils'
Dir.mktmpdir do |t| t=File.realpath(t); WorkingDir.chdir(t) do
  FileUtils.mkdir_p %w[a/b lnk_to/x sp\ ace +d -e ~h]; File.symlink('lnk_to/x','k'); %w[a/b/f.c lnk_to/f.c k/g.c f.c].each { |f| File.write(f,'') }; File.symlink('../lnk_to/f.c','a/l.c')
  slow = ->(x) { PathRef.key( x.include?('..') ? PathRef.of(x, source: :list).absolute : ListedPath.absolute(x) ) }
  dirs = ['', './', 'a/', 'a/b/', 'a//b/', 'k/', 'k/../', 'a/../k/', './k/', 'sp ace/', ' lead/', '+d/', '-e/', '~h/', '~/', '/', "#{t}/", "#{t}/k/", 'gone/', 'gone/../a/', 'a\\b/', 'a/./b/', '../', 'a /', '+:a/', '-:a/']
  names = ['f.c','g.c','l.c','x','.','..','', ' f.c','f.c ','~f','+:f','-:f','a:b','+f','-f','.hid','f\\g','f..c','...',"n\nl","t\t"]
  bad = 0; n = 0
  2.times { dirs.product(names).each { |d,f| x=d+f; next if x.empty?; n+=1; g=ListedPath.place(x); w=slow.(x); (bad+=1; p [x,g,w]) unless g==w } }
  puts "#{n} texts, #{bad} differ"
  texts = (1..5000).map { |i| "a/b/f#{i}.c" }; 3.times { puts Benchmark.realtime { texts.each { |x| ListedPath.place(x) } }.round(4) }
end end
