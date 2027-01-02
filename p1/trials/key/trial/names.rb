# trial/names.rb <ceedling tree> [raw]
# Step 4. One header of each odd name, included by one C file. Each compiler writes its `-E` output and
# its `.d` file, and each parser of <ceedling tree> reads them. Prints what each parser gave.
# `ok` is the header's own name. Anything else is printed.
require 'tmpdir'; require 'fileutils'; require 'open3'; require 'stringio'
tree, raw = ARGV
$LOAD_PATH.unshift "#{tree}/lib", "#{tree}/vendor/diy/lib"
%w[rake ceedling/constants ceedling/encodinator ceedling/includes/includes ceedling/dependencies/gcc_dependency_parser ceedling/filesystem/path_matcher ceedling/quote_include_isolation
   ceedling/preprocess/preprocessinator_bare_includes_extractor].each { |f| require f }
require 'constructor'
require 'ceedling/preprocess/preprocessinator_line_marker_includes_extractor'
require 'ceedling/filesystem/file_wrapper'
NAMES = [['space', 'a b.h'], ['tab', "a\tb.h"], ['hash', 'a#b.h'], ['$', 'a$b.h'], ['$$', 'a$$b.h'], ['bs', 'a\\b.h'], ['bs space', 'a\\ b.h'], ['bs bs space', 'a\\\\ b.h'],
         ['bs hash', 'a\\#b.h'], ['bs bs hash', 'a\\\\#b.h'], ['bs 101', 'a\\101.h'], ['quote', 'a"b.h'], ['percent', 'a%b.h'], ['UTF-8', 'é.h'], ['Latin-1', "\xE9.h".b],
         ['colon space', 'a: b.h'], ['lead space', ' a.h'], ['trail space', 'a.h '], ['climb', 'x/../a.h']]
W = Dir.mktmpdir; Dir.chdir(W); FileUtils.mkdir_p('inc/x')
marker = PreprocessinatorLineMarkerIncludesExtractor.new(include_factory: nil, file_wrapper: nil)
say = ->(want, got) do
  got = got.reject { |g| g.nil? || g.b.include?('stdc-predef') }
  next 'nothing' if got.empty?
  enc = got.any? { |g| g.encoding == Encoding::BINARY && !g.ascii_only? && g.b.force_encoding('UTF-8').valid_encoding? } ? ' (binary, equals no listed path)' : ''
  got.any? { |g| g.b == want.b } ? "ok#{enc}" : got.map { |g| g.b.inspect }.join(', ')
end
puts '| Name | Compiler | marker | Line marker | `.d` text | Dependency file | Restored paths | Bare includes |', "|#{' --- |' * 8}"
NAMES.each_with_index do |(label, name), i|
  want = label == 'climb' ? 'inc/a.h' : "inc/#{name}"
  File.binwrite(want.b, "extern int v;\n")
  q = name.include?('"') ? "<#{name}>" : "\"#{name}\""
  File.binwrite("t#{i}.c", "#include ".b + q.b + "\nint v;\n".b)
  %w[gcc gcc-14 clang].each do |cc|
    out, = Open3.capture3(cc, '-Iinc', '-E', '-MMD', '-MP', '-MF', "#{i}.d", "t#{i}.c", binmode: true)
    d    = File.binread("#{i}.d")
    line = out.b.lines.find { |l| l =~ /\A# 1 "inc/n }.to_s.chomp
    dep  = d.lines.first.sub(/\A\S+ \S+ /n, '').chomp
    text = File.read("#{i}.d")
    m = (marker.send(:parse_markers, StringIO.new(out.b)).map { |x| x.path }.reject { |x| x.b =~ /\A(t\d+\.c|\/usr)/n }.uniq rescue ["#{$!.class}"])
    g = (GccDependencyParser.new.parse(text).values.flatten.reject { |x| x.b =~ /\At\d+\.c/n } rescue ["#{$!.class}"])
    iso = QuoteIncludeIsolator::Isolation
    r = (iso.allocate.send(:unescaped, dep.b) rescue ["#{$!.class}"])
    b = (PreprocessinatorBareIncludesExtractor.extract_includes(text).map(&:filepath) rescue ["#{$!.class}"])
    puts "| #{label} | #{cc} | `#{line[/"(.*)"/n, 0].inspect[1..-2]}` | #{say.(want, m)} | `#{dep.inspect[1..-2]}` | #{say.(want, g)} | #{say.(want, [r.first])} | #{say.(want, b)} |"
  end
end
