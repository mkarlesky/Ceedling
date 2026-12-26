# For each wrong value: the width every compile of the project's own code sees on master, and on the branch in the first form and the second, where
# it differs from the plain source. Which form first has the wrong side tells who brought it in.
#   ruby forms.rb RESULTS.jsonl...   (a directory named *direct* holds --direct projects)
# Needs MASTER, BRANCH (checkouts) and TRIAL_SHIMS. N and J pick a share: N=0 J=4 for the first quarter.
require_relative 'run'; require 'shellwords'
all=ARGV.flat_map{|a| d=File.dirname(a)=~/direct/ ? "direct" : ""; File.readlines(a).map{|l| JSON.parse(l).merge("dir"=>d)}}.select{|x|x["class"]=="WRONG_VALUE"}
all.each_with_index.select{|_,i| i%ENV['J'].to_i==ENV['N'].to_i}.map(&:first).each do |x|
  w=(@work ||= Dir.mktmpdir("campaign")); b=Campaign::Bench.new(w,{'branch'=>ENV['BRANCH'],'master'=>ENV['MASTER']},ENV['TRIAL_SHIMS'],x["cc"]||'gcc13')
  p=Campaign::Project.new(x["seed"],x["index"],w+"/plain",direct: x["dir"]=="direct")
  fl=p.send(:search_dirs).map{|s|"-I#{s}"}+Array(p.settings.dig(:defines,:test)).map{|s|"-D#{s}"}
  macros=p.mods.select(&:ask).map{|m| "#{m.up}_WIDTH"}.uniq
  read=->(text,args,near){ f=File.join(File.dirname(near),'al__.c'); File.write("#{b.app}/#{f}",text+"\n"+macros.map{|m| "long WANT_#{m.downcase} = #{m};\n"}.join); o,_=Open3.capture2e('gcc','-E','-P','-w',*args,f,chdir: b.app); File.delete("#{b.app}/#{f}"); o.scan(/WANT_(\w+) = (\d+);/).to_h }
  got={}; ex=nil
  %w[master branch].each{|l| r=b.build(p.files,p.settings,l); ex=r
    File.readlines(w+'/gcc.log').grep(/ -c /).grep(/-o \S*(partial_\w+_impl|_t_\/test\/test_\w+)\.o/).each{|line| a=line.split; o=a[a.index('-o')+1]; src=a.find{|t| t=~/\.c$/}; next unless src && File.exist?("#{b.app}/#{src}")
      args=a.select{|t| t=~/^-[ID]/}; g=(got[File.basename(o)]||={}); tx=File.read("#{b.app}/#{src}"); g[l]=read[tx,args,src]; if l=='branch' then f1=args.reject{|z| z=~/SECOND_FORM/}; g['one']=read[tx,f1,src]; g['two']=read[tx,f1+['-DCEEDLING_PARTIALS_SECOND_FORM'],src]; g['used']=args.size==f1.size ? 1 : 2 end}}   # the last compile of an object wins
  plain=p.mods.select(&:c).to_h{|m| [m.name, read[p.tree[m.c],fl,m.c]]}
  puts "#{x["seed"]}/#{x["index"]}"
  tp=p.send(:test_text,false,plain: true).lines.grep(/^#include|^#define/).grep_v(/"(unity|ceedling|mock_)/).join
  plain[:test]=read[tp,fl,'x.c']
  got.each{|o,h| n=o[/partial_(\w+)_impl/,1]; pl=n ? plain[n] : plain[:test]; next unless pl&&h["branch"]
    macros.map(&:downcase).each{|m| v=[pl[m],h["master"]&.[](m),h["one"][m],h["two"][m]]; next if v[0].nil? || h["branch"][m].nil? || h["branch"][m]==v[0]
     puts "   #{o} #{m}: plain=#{v[0]} master=#{v[1].inspect} first=#{v[2].inspect} second=#{v[3].inspect} used=#{h["used"]}"}}
end
