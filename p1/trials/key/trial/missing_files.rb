# trial/missing_files.rb [folding dir]
# Step 1. The key of build/out/a.o before and after each thing appears, and whether a list made before finds it.
require 'tmpdir'; require 'fileutils'
$LOAD_PATH.unshift File.expand_path('../lib', __dir__)
%w[ceedling/paths/path_ref ceedling/paths/path_list ceedling/paths/collection_index].each { |f| require f }
FOLD = ARGV[0]
def memo = PathRef.instance_variable_get(:@reals)
def tell(title, steps, path)
  dir = File.realpath(Dir.mktmpdir); Dir.chdir(dir); WorkingDir.remember(dir); PathRef.reset
  short = ->(p) { p.to_s.sub("#{dir}/", '').sub(FOLD.to_s.empty? ? '-' : FOLD, '<folding>') }
  steps.shift.last.call if steps.first.first.nil?
  list = PathList.new([path]); index = CollectionIndex.new(list)
  row  = ["at first: `#{short.(ListedPath.place(path))}`"]
  steps.each do |name, act|
    act.call
    fresh = PathRef.key(File.expand_path(path)); held = list.include?(path)
    row << "#{name}: `#{short.(fresh)}`, old list #{held ? 'finds' : 'MISSES'} it#{held == !index.exact(path).nil? ? '' : ', index differs'}, remembered: #{memo.keys.map { |k| short.(k) }.reject { |k| k.start_with?('/') }.join(' ').then { |t| t.empty? ? 'nothing below the project' : t }}"
  end
  PathRef.reset; row << "a new process: `#{short.(PathRef.key(File.expand_path(path)))}`"
  puts "| #{title} | #{row.join('<br>')} |"
end
mk = ->(d) { -> { FileUtils.mkdir_p(d) } }; touch = ->(f, t = '') { -> { FileUtils.mkdir_p(File.dirname(f)); File.write(f, t) } }; ln = ->(to, at) { -> { File.symlink(to, at) } }
puts '| Case | Keys |', '| --- | --- |'
tell('nothing exists, then directories, then the file', [['build/', mk.('build')], ['build/out/', mk.('build/out')], ['the file', touch.('build/out/a.o')]], 'build/out/a.o')
tell('`build` is a link to a directory from the start', [[nil, -> { Dir.mkdir('disk'); File.symlink('disk', 'build') }], ['build/out/', mk.('build/out')], ['the file', touch.('build/out/a.o')]], 'build/out/a.o')
tell('`build` appears as a link, after the list was made', [['the link', -> { Dir.mkdir('disk'); File.symlink('disk', 'build') }], ['the file', touch.('build/out/a.o')]], 'build/out/a.o')
tell('`build` is a dangling link, and its target appears', [[nil, ln.('disk', 'build')], ['the target', mk.('disk')], ['the file', touch.('build/out/a.o')]], 'build/out/a.o')
tell('the file appears as a link to a file', [['the link', -> { FileUtils.mkdir_p('gen'); File.write('real.c', ''); File.symlink('../real.c', 'gen/a.c') }]], 'gen/a.c')
tell('a file is replaced by a link to another', [[nil, touch.('gen/a.c')], ['the link', -> { File.write('real.c', ''); File.rename('gen/a.c', 'gen/old.c'); File.symlink('../real.c', 'gen/a.c') }]], 'gen/a.c')
tell('a link `gen` → `v1` is pointed at `v2` during the run', [[nil, -> { Dir.mkdir('v1'); Dir.mkdir('v2'); File.write('v1/a.c', ''); File.write('v2/a.c', ''); File.symlink('v1', 'gen') }], ['asked again', -> {}], ['gen → v2', -> { File.symlink('v2', 'new'); File.rename('new', 'gen') }]], 'gen/a.c')
tell('a directory `gen` becomes a link to `v2`', [[nil, touch.('gen/a.c')], ['the link', -> { touch.('v2/a.c').call; File.rename('gen', 'old'); File.symlink('v2', 'gen') }]], 'gen/a.c')
if FOLD
  sub = ->(n) { d = "#{FOLD}/#{n}#{rand(10**9)}"; Dir.mkdir(d); d }
  tell('`gen` appears as a link into a folding disk', [['the link', -> { d = sub.('x'); File.write("#{d}/Aa.c", ''); File.symlink(d, 'gen') }]], 'gen/Aa.c')
end
# The same questions of the version before P1, whose key is text
puts "\nBefore P1 the place is the absolute text, so none of these steps changes it."
