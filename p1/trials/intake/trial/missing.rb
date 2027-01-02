# missing.rb <ceedling tree>   Step 4: the key before and after a file, a directory or a link appears.
$LOAD_PATH.unshift "#{ARGV[0]}/lib"; require 'tmpdir'; require 'fileutils'; require 'ceedling/paths/collection_index'
proto = defined?(PathRef)
reset = -> { PathRef.reset if proto }
cases = {
  'file appears' => ['build/out/a.o', ->{ FileUtils.mkdir_p('build/out') }, ->{ File.write('build/out/a.o', '') }],
  'its directory and the file appear' => ['build/out/a.o', ->{}, ->{ FileUtils.mkdir_p('build/out'); File.write('build/out/a.o', '') }],
  'the build root appears as a link' => ['build/out/a.o', ->{ FileUtils.mkdir_p('away/out') }, ->{ File.symlink('away', 'build') }],
  'a directory is replaced by a link to another' => ['gen/a.c', ->{ FileUtils.mkdir_p(%w[gen away]); File.write('gen/a.c', ''); File.write('away/a.c', '') }, ->{ FileUtils.rm_r('gen'); File.symlink('away', 'gen') }],
  'the file appears as a link' => ['gen/a.c', ->{ FileUtils.mkdir_p(%w[gen away]); File.write('away/b.c', '') }, ->{ File.symlink('../away/b.c', 'gen/a.c') }],
  'a dangling link gains its target' => ['gen/a.c', ->{ FileUtils.mkdir_p(%w[gen away]); File.symlink('../away/b.c', 'gen/a.c') }, ->{ File.write('away/b.c', '') }],
  'a file is replaced by a link' => ['gen/a.c', ->{ FileUtils.mkdir_p(%w[gen away]); File.write('gen/a.c', ''); File.write('away/b.c', '') }, ->{ FileUtils.rm('gen/a.c'); File.symlink('../away/b.c', 'gen/a.c') }],
  'a file is replaced by a file' => ['gen/a.c', ->{ FileUtils.mkdir_p('gen'); File.write('gen/a.c', '') }, ->{ FileUtils.rm('gen/a.c'); File.write('gen/a.c', 'x') }],
  '`new/../a.c`, and `new` appears as a link' => ['new/../a.c', ->{ FileUtils.mkdir_p('away/sub') }, ->{ File.symlink('away/sub', 'new') }],
}
puts "| What happens | Key before | Key after | An old list finds it by the same text | by its real spelling | A fresh run's key |", "|#{' --- |' * 6}"
cases.each do |name, (path, before, after)|
  Dir.mktmpdir do |d| Dir.chdir(d) do
    WorkingDir.forget; reset.(); before.()
    root = File.realpath(d); short = ->(k) { k.to_s.delete_prefix("#{root}/") }
    list = PathList.new([path]); k1 = ListedPath.place(path); after.()
    k2 = ListedPath.place(path); real = File.exist?(path) ? File.realpath(path) : path
    found = [list.include?(path), list.include?(real)]
    reset.(); k3 = ListedPath.place(path)
    puts "| #{name} | `#{short.(k1)}` | `#{short.(k2)}` | #{found.map { |f| f ? 'yes' : '**no**' }.join(' | ')} | `#{short.(k3)}`#{' **differs**' if k3 != k2} |"
  end end
end
