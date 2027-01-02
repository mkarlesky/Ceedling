# NEW=<checkout of the prototype> WORK=<empty directory> ruby 07_index_and_many.rb
# 1. CollectionIndex#exact as the checklist leaves it (ListedPath.absolute) and as "The key and the place" needs it (place).
# 2. LinkedFiles with more than two links, a link in the source's own directory, and one directory by two paths.
require 'fileutils'
NEW = ENV.fetch('NEW'); $:.unshift "#{NEW}/lib"; Dir.chdir( ENV.fetch('WORK') )
require 'constructor'; require 'ceedling/constants'; require 'ceedling/filesystem/file_wrapper'; require 'ceedling/filesystem/project_paths'
require 'ceedling/paths/linked_files'; require 'ceedling/paths/path_list'; require 'ceedling/paths/collection_index'
class Log; attr_reader :all; def initialize = @all=[]; def log(m,*_) = @all << m; end
def put(n,t) = (FileUtils.mkdir_p(File.dirname(n)); File.write(n,t))
put 'real/a.c','int a;'; File.symlink('real','lnk')
list = PathList.new(['lnk/a.c','real/a.c'])
index = CollectionIndex.new(list)
puts "the list holds #{list.to_a.inspect}, include?( 'real/a.c' ) #{list.include?('real/a.c')}"
puts "exact( 'real/a.c' ): by place #{index.exact('real/a.c').inspect}, by absolute #{list.to_h{|f|[ListedPath.absolute(f),f]}[ListedPath.absolute('real/a.c')].inspect}"
put 'common/u.c',"#include \"cfg.h\"\n"; %w[a b c d].each{|d| FileUtils.mkdir_p("src/#{d}"); File.symlink('../../common/u.c',"src/#{d}/u.c")}
put 'src/a/cfg.h','1'; File.symlink('../a/cfg.h','src/b/cfg.h'); put 'src/c/cfg.h','2'; File.symlink('u.c','src/a/u2.c'); File.symlink('a','src/e')
say = ->(files){ log=Log.new; kept=LinkedFiles.new(file_wrapper: FileWrapper.new(loginator: log, verbosinator: nil), loginator: log).sources(files, search: []); puts "#{files.inspect} -> #{kept.to_a.inspect}, told of #{log.all.map{|m| m[/code\. '(.*?)'/,1]}.inspect}" }
say.(%w[src/a/u.c src/b/u.c src/c/u.c src/d/u.c]); say.(%w[src/a/u.c src/a/u2.c]); say.(%w[src/a/u.c src/e/u.c]); say.(%w[src/a/u.c common/u.c])
