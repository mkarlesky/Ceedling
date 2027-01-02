# escapes.rb <ceedling tree>   Step 9: names as GCC and Clang really write them, and what each parser makes of them.
# Prints one row per name: the bytes written and the names read back.
tree = ARGV[0]; $LOAD_PATH.unshift "#{tree}/lib", "#{tree}/vendor/cmock/lib"
require 'tmpdir'; require 'fileutils'; require 'open3'; require 'rubygems'; require 'bundler/setup' rescue nil
Encoding.default_external = 'UTF-8'
require 'ceedling/constants'; require 'ceedling/encodinator'; require 'constructor'
require 'ceedling/dependencies/gcc_dependency_parser'
require 'ceedling/preprocess/preprocessinator_line_marker_includes_extractor'
require 'ceedling/preprocess/preprocessinator_reconstructor'
NAMES = { space: 'a b', two_spaces: 'a  b', hash: 'a#b', dollar: 'a$b', backslash: 'a\\b', back_space: 'a\\ b', back_hash: 'a\\#b',
          back2_hash: 'a\\\\#b', back2_space: 'a\\\\ b', quote: 'a"b', percent: 'a%b', tab: "a\tb", utf8: 'añb', latin1: "a\xF1b", colon: 'a:b', colon_space: 'a: b', lead_space: ' ab', control: "a\x01b" }
extractor = PreprocessinatorLineMarkerIncludesExtractor.allocate
recon = PreprocessinatorReconstructor.allocate
show = ->(t) { t.nil? ? 'nil' : t.dup.force_encoding('BINARY').inspect[1..-2].gsub('\\\\', '\\').gsub('|', '&#124;') }
puts "| name | compiler | marker as written | marker read | body kept | .d as written | .d read |", "|#{' --- |' * 7}"
Dir.mktmpdir do |d|
  Dir.chdir(d) do
    WorkingDir.forget
    NAMES.each do |kind, name|
      header = "#{name}.h"; File.binwrite(header, "int f(void);\n")
      File.binwrite('main.c', "#include \"#{header}\"\nint g;\n".b)
      # a second file is the source itself, named the same way
      File.binwrite("#{name}.c", "int body_kept;\n")
      %w[gcc clang].each do |cc|
        Open3.capture2e("#{cc} -MMD -MF m.d -MT out.o -E main.c -o m.i")
        raw = File.exist?('m.i') ? File.binread('m.i').lines.find { |l| l.b.include?('.h"') && !l.b.include?('stdc-predef') } : nil
        next puts("| #{kind} | #{cc} | not built | | | | |") if raw.nil?
        written = raw[/"(.*)"/n, 1]
        read = begin
          m = extractor.send(:parse_markers, StringIO.new(raw)); m.empty? ? nil : m.first.path
        rescue => e then "#{e.class}" end
        Open3.capture2e(cc, '-E', "#{name}.c", '-o', 'n.i')
        kept = begin
          out = StringIO.new; recon.send(:_scan_expansion_for_file, File.open('n.i'), "#{name}.c") { |l| out << l }; out.string.include?('body_kept')
        rescue => e then "#{e.class}: #{e.message[0, 60]}" end
        dep = File.binread('m.d').delete_suffix("\n")
        deps = GccDependencyParser.new.parse(File.read('m.d', encoding: 'UTF-8')).values.first.to_a - ['main.c'] rescue ["#{$!.class}"]
        ok = ->(t) { t.to_s.b.delete_prefix('./') == header.b ? 'right' : "**#{show.(t)}**" }
        puts "| #{kind} | #{cc} | `#{show.(written)}` | #{ok.(read)} | #{kept == true ? 'yes' : "**#{kept || 'no'}**"} | `#{show.(dep.gsub("\\\n", '').sub(/.*main\.c\s*/mn, ''))}` | #{deps.size == 1 ? ok.(deps.first) : "**#{deps.map(&show).join(' , ')}**"} |"
      end
      FileUtils.rm_f(Dir.children('.').map { |f| File.join('.', f) })
    end
  end
end
