# The size of each type in each object the branch built, beside a plain compile of the project's own sources: one line where objects disagree.
#   ruby sizes.rb RESULTS.jsonl...   (a directory named *direct* holds --direct projects). Needs gdb.
# Needs MASTER, BRANCH (checkouts) and TRIAL_SHIMS. N and J pick a share: N=0 J=4 for the first quarter.
require_relative 'run'
WORK = Dir.mktmpdir('campaign'); n,j=ENV['N'].to_i,ENV['J'].to_i
rows=ARGV.flat_map{|a| d=File.dirname(a)=~/direct/ ? "direct" : ""; File.readlines(a).map{|l| JSON.parse(l).merge("dir"=>d)}}.select{|x| ENV['ONLY'] ? ENV['ONLY'].split(',').include?("#{x['seed']}/#{x['index']}") : %w[fixed WRONG_VALUE].include?(x["class"])}
rows=rows.each_with_index.select{|_,i| i%j==n}.map(&:first)
def sizes(files, dir, types)
  files.to_h do |o|
    args=types.flat_map{|t| ['-ex',"printf \"SZ #{t} %d\\n\", sizeof(#{t})"]}
    out,_=Open3.capture2e('gdb','-nx','-batch',*args,o,chdir: dir)
    [o.sub(%r{.*/_t_/},''), out.scan(/^SZ (.+) (\d+)$/).to_h{|a,b|[a,b.to_i]}]
  end
end
w=WORK
tot=Hash.new(0)
rows.each do |x|
  cc=x["cc"]||'gcc13'
  b=Campaign::Bench.new(w,{'branch'=>ENV['BRANCH']},ENV['TRIAL_SHIMS'],cc)
  p=Campaign::Project.new(x["seed"],x["index"],w+"/plain",direct: x["dir"]=="direct")
  types=p.mods.select(&:sized?).map(&:tref).uniq
  b.build(p.files,p.settings,'branch')
  objs=Dir.glob(b.app+'/build/test/out/**/*.o').reject{|f| f=~/(unity|cmock|_runner)\.o$/}
  got=sizes(objs,b.app,types)
  bad=types.select{|t| got.values.map{|h|h[t]}.compact.uniq.size>1}
  tot[x["class"]]+=1
  next if bad.empty?
  tot["#{x["class"]} disagree"]+=1
  flags=p.send(:search_dirs).map{|s|"-I#{s}"}+Array(p.settings.dig(:defines,:test)).map{|d|"-D#{d}"}
  plain={}
  p.tree.keys.grep(/\.c$/).reject{|f| f=~/^test|support/ || p.decoys.key?(f)}.each{|f| system('gcc','-g','-fno-eliminate-unused-debug-types','-w','-c',*flags,f,'-o',"#{w}/p.o",chdir: b.app,err: File::NULL) and plain[f]=sizes(["#{w}/p.o"],b.app,types).values.first}
  bad.each{|t| puts "#{x["seed"]}/#{x["index"]} #{x["class"]} #{t}: branch #{got.map{|o,h| h[t]&&"#{o}=#{h[t]}"}.compact.join(' ')} | plain #{plain.map{|o,h| h[t]&&"#{o}=#{h[t]}"}.compact.join(' ')}"}
rescue => e
  puts "#{x["seed"]}/#{x["index"]} ERROR #{e.class} #{e.message[0,200]}"
end
puts "TOTAL #{tot}"
