# NEW=<checkout of the prototype> WORK=<empty directory> ruby 01_walk_matrix.rb
# For each case: two links to common/uart.c, compiled by a real compiler by each path, as a release does. Compares the
# object files byte for byte with what LinkedFiles#sources says. WRONG marks a difference without a warning, or the reverse.
require 'fileutils'; require 'open3'
NEW = ENV.fetch('NEW'); WORK = ENV.fetch('WORK')
$:.unshift "#{NEW}/lib", "#{NEW}/vendor/cmock/lib"
require 'constructor'; require 'ceedling/constants'; require 'ceedling/filesystem/file_wrapper'
require 'ceedling/filesystem/project_paths'; require 'ceedling/paths/linked_files'
class Log; attr_reader :all; def initialize; @all=[]; end; def log(m,*_); @all << m; end; end
A='src/a/uart.c'; B='src/b/uart.c'; C='common/uart.c'
U="int UART(void){ return V; }\n"
def one(a,b=nil) = { 'src/a/cfg.h'=>"#define V 1\n", 'src/b/cfg.h'=>"#define V 2\n" }
CASES = {
 # name => [files, links, flags, compiler, paths]
 'plain' => [one(1).merge(C=>"#include \"cfg.h\"\nint f(void){return V;}\n")],
 'angle, -Isrc/a -Isrc/b' => [one(1).merge(C=>"#include <cfg.h>\nint f(void){return V;}\n"),{},%w[-Isrc/a -Isrc/b]],
 'angle include_next in source' => [{'inc/cfg.h'=>"#define V 3\n",C=>"#include_next <cfg.h>\nint f(void){return V;}\n"},{},%w[-Iinc]],
 'quoted include_next in source' => [one(1).merge(C=>"#include_next \"cfg.h\"\nint f(void){return V;}\n"),{},%w[-Iinc]],
 'include_next in a wrapper beside both' => [{'common/stdint.h'=>"#include_next <stdint.h>\n",C=>"#include \"stdint.h\"\nuint8_t f(void){return 1;}\n"},{'src/a/stdint.h'=>'common/stdint.h','src/b/stdint.h'=>'common/stdint.h'}],
 '-iquote' => [{'src/a/cfg.h'=>"#define V 1\n",'q/cfg.h'=>"#define V 2\n",C=>"#include \"cfg.h\"\nint f(void){return V;}\n"},{},%w[-iquote q]],
 '-isystem' => [{'src/b/cfg.h'=>"#define V 1\n",'q/cfg.h'=>"#define V 2\n",C=>"#include \"cfg.h\"\nint f(void){return V;}\n"},{},%w[-isystem q]],
 '__has_include' => [{'src/b/board.h'=>"\n",C=>"#if __has_include(\"board.h\")\n#define V 2\n#else\n#define V 1\n#endif\nint f(void){return V;}\n"}],
 '__FILE__' => [{C=>"const char *f(void){return __FILE__;}\n"}],
 '__FILE__ by assert()' => [{C=>"#include <assert.h>\nint f(int x){assert(x);return x;}\n"}],
 '__BASE_FILE__' => [{C=>"const char *f(void){return __BASE_FILE__;}\n"}],
 '#include __FILE__' => [{C=>"#ifndef L\n#define L 1\n#include __FILE__\n#else\nint f(void){return 1;}\n#endif\n"},{},%w[-I.]],
 'include in a block that is off' => [one(1).merge(C=>"#if 0\n#include \"cfg.h\"\n#endif\nint f(void){return 1;}\n")],
 'include in a block comment' => [one(1).merge(C=>"/*\n#include \"cfg.h\"\n*/\nint f(void){return 1;}\n")],
 'include in a line comment carried on' => [one(1).merge(C=>"// old \\\n#include \"cfg.h\"\nint f(void){return 1;}\n")],
 'comment before the name' => [one(1).merge(C=>"/* x */ # /* y */ include /* z */ \"cfg.h\"\nint f(void){return V;}\n")],
 'split between include and name' => [one(1).merge(C=>"#include \\\n  \"cfg.h\"\nint f(void){return V;}\n")],
 'split inside include' => [one(1).merge(C=>"#inc\\\nlude \"cfg.h\"\nint f(void){return V;}\n")],
 'BOM, include on line 1' => [one(1).merge(C=>"\xEF\xBB\xBF#include \"cfg.h\"\nint f(void){return V;}\n")],
 'form feed before #' => [one(1).merge(C=>"\f#include \"cfg.h\"\nint f(void){return V;}\n")],
 'vertical tab after include' => [one(1).merge(C=>"#include\v\"cfg.h\"\nint f(void){return V;}\n")],
 'CR LF' => [one(1).merge(C=>"#include \"cfg.h\"\r\nint f(void){return V;}\r\n")],
 'CR alone' => [one(1).merge(C=>"int g;\r#include \"cfg.h\"\rint f(void){return V;}\r")],
 'digraph' => [one(1).merge(C=>"%:include \"cfg.h\"\nint f(void){return V;}\n")],
 'trigraph, -trigraphs' => [one(1).merge(C=>"??=include \"cfg.h\"\nint f(void){return V;}\n"),{},%w[-trigraphs]],
 '#import' => [one(1).merge(C=>"#import \"cfg.h\"\nint f(void){return V;}\n")],
 'apostrophe in #error, then comment' => [one(1).merge(C=>"#if 0\n#error don't /* x\n */\n#endif\n#include \"cfg.h\"\nint f(void){return V;}\n")],
 'string that holds /*' => [one(1).merge(C=>"const char *s=\"/*\";\n#include \"cfg.h\"\nint f(void){return V;}\n")],
 'inline asm .include' => [{'src/a/v.inc'=>".long 1\n",'src/b/v.inc'=>".long 2\n",C=>"__asm__(\".include \\\"v.inc\\\"\");\nint f(void){return 1;}\n"},{},%w[-Wa,-Isrc/b]],
 'header ring' => [{'common/x.h'=>"#ifndef X\n#define X\n#include \"y.h\"\n#endif\n",'common/y.h'=>"#include \"x.h\"\n#include \"cfg.h\"\n",C=>"#include \"x.h\"\nint f(void){return V;}\n"}.merge(one(1)),%w[a b].flat_map{|d|%w[x y].map{|h|["src/#{d}/#{h}.h","common/#{h}.h"]}}.to_h],
 'header ring, all the same' => [{'common/x.h'=>"#ifndef X\n#define X\n#include \"y.h\"\n#endif\n",'common/y.h'=>"#include \"x.h\"\n",C=>"#include \"x.h\"\nint f(void){return 1;}\n"},%w[a b].flat_map{|d|%w[x y].map{|h|["src/#{d}/#{h}.h","common/#{h}.h"]}}.to_h],
 'header is a directory beside one' => [{'src/a/cfg.h/keep'=>"",'inc/cfg.h'=>"#define V 1\n",C=>"#include \"cfg.h\"\nint f(void){return V;}\n"},{},%w[-Iinc]],
 '.inc beside both, which parts' => [one(1).merge('common/body.inc'=>"#include \"cfg.h\"\n",C=>"#include \"body.inc\"\nint f(void){return V;}\n"),{'src/a/body.inc'=>'common/body.inc','src/b/body.inc'=>'common/body.inc'}],
 '.c included' => [one(1).merge('common/body.c'=>"#include \"cfg.h\"\nint f(void){return V;}\n",C=>"#include \"body.c\"\n"),{'src/a/body.c'=>'common/body.c','src/b/body.c'=>'common/body.c'}],
 'climb ../' => [{'common/h.h'=>"#include \"cfg.h\"\n",'src/h.h'=>"#include \"cfg.h\"\n",'src/cfg.h'=>"#define V 1\n",C=>"#include \"../h.h\"\nint f(void){return V;}\n"}],
 'three links deep' => [one(1).merge('deep/uart.c'=>"#include \"cfg.h\"\nint f(void){return V;}\n"),{C=>'mid/uart.c','mid/uart.c'=>'deep/uart.c'}],
 'Latin-1 name, two files' => [{"src/a/c\xE9.h".b=>"#define V 1\n","src/b/c\xE9.h".b=>"#define V 2\n",C=>"#include \"c\xE9.h\"\nint f(void){return V;}\n".b}],
 'UTF-8 name, two files' => [{"src/a/cé.h"=>"#define V 1\n","src/b/cé.h"=>"#define V 2\n",C=>"#include \"cé.h\"\nint f(void){return V;}\n"}],
 'header by -I in the kept directory' => [{'src/a/uart.h'=>"#define V 1\n",C=>"#include \"uart.h\"\nint f(void){return V;}\n"},{},%w[-Isrc/a -Isrc/b]],
 'two copies of one header' => [{'src/a/uart.h'=>"#define V 1\n",'src/b/uart.h'=>"#define V 1\n",C=>"#include \"uart.h\"\nint f(void){return V;}\n"}],
 'includer stack, clang -fms-compatibility' => [one(1).merge('inc/mid.h'=>"#include \"cfg.h\"\n",C=>"#include \"mid.h\"\nint f(void){return V;}\n"),{},%w[-fms-compatibility -Iinc],'clang'],
 'name by a macro, same header' => [{'inc/cfg.h'=>"#define V 1\n",C=>"#define CFG <cfg.h>\n#include CFG\nint f(void){return V;}\n"},{},%w[-Iinc]],
 'macro with digits/$' => [one(1).merge(C=>"#define $CFG \"cfg.h\"\n#include $CFG\nint f(void){return V;}\n")],
 'header unreadable: dangling beside one' => [{'inc/cfg.h'=>"#define V 1\n",C=>"#include \"cfg.h\"\nint f(void){return V;}\n"},{'src/a/cfg.h'=>'none.h'},%w[-Iinc]],
 'a hard link header' => [{'src/a/cfg.h'=>"#define V 1\n",:hard=>['src/a/cfg.h','src/b/cfg.h'],C=>"#include \"cfg.h\"\nint f(void){return V;}\n"}],
 'constructor, same objects' => [{C=>"extern int n;\n__attribute__((constructor)) static void reg(void){ n++; }\n"}],
}
def put(n,t)= (FileUtils.mkdir_p(File.dirname(n)); File.binwrite(n,t))
printf "%-46s %-22s %-8s %s\n", 'Case','Objects','Warns','Verdict'
CASES.each_with_index do |(name,(files,links,flags,cc)),i|
  # A process each, since PathRef and ProjectPaths remember the working directory
  dir="#{WORK}/m#{i}"; FileUtils.mkdir_p(dir); $stdout.flush; Process.wait( fork { Dir.chdir(dir) do
    hard=(files=files.dup).delete(:hard)
    files.each{|n,t| put(n,t)}; (FileUtils.mkdir_p(File.dirname(hard[1])); FileUtils.ln(*hard)) if hard
    {A=>C,B=>C}.merge(links||{}).each{|n,t| FileUtils.mkdir_p(File.dirname(n)); File.symlink(File.join(Dir.pwd,t),n)}
    objs=[A,B].map{|s| o=s.tr('/','_')+'.o'; out,st=Open3.capture2e(cc||'gcc','-c',*(flags||[]),s,'-o',o); st.success? ? File.binread(o) : "stops: #{out.b[/error: .*/]}"[0,60]}
    state = objs.any?{|o|o.start_with?('stops')} ? objs.map{|o|o.start_with?('stops')?'stops':'ok'}.join('/') : (objs[0]==objs[1] ? 'same':'DIFFER')
    log=Log.new
    warn = begin
      LinkedFiles.new(file_wrapper: FileWrapper.new(loginator: log, verbosinator: nil), loginator: log).sources([A,B], search: (flags||[]).grep(/\A-I/).map{|f| f[2..]}); log.all.empty? ? 'no':'yes'
    rescue => e then "#{e.class}: #{e.message[0,60]}" end
    differ = state=='DIFFER' || state=='ok/stops' || state=='stops/ok'
    verdict = warn.include?(':') ? 'RAISES' : (differ && warn!='yes') ? 'WRONG: silent' : (state=='same' && warn!='no') ? 'WRONG: untrue' : ''
    printf "%-46s %-22s %-8s %s\n", name,state,warn,verdict
    puts '      '+log.all.join[/(The #include.*)/].to_s if verdict=~/untrue/ || name=~/_next/
  end } )
end
