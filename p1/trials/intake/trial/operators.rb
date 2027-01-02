# operators.rb <prototype tree>   ShellQuoting.operators on settings a person might write, and what sh does with each.
$LOAD_PATH.unshift "#{ARGV[0]}/lib"; require 'open3'; require 'ceedling/tools/shell_quoting'
TEXTS = ['src/a b', 'src/r&d', 'C:/Program Files (x86)/x', 'src/$HOME', 'src/`id`', 'src;x', 'src|x', 'src/**/*.c', 'src/a[1]', 'src/{a,b}', 'src/#x', 'src/%PATH%', 'src/a^b', 'src/!x', '~/src', "src/it's", 'src/a"b', '#{1 + 1}/src', 'src/a>b', '$(pwd)/src', 'src/a\\$b', 'src/$', 'src/a$b', 'src/a$1']
puts '| Setting | `windows: false` | `windows: true` | In double quotes, `sh` gives |', '| --- | --- | --- | --- |'
TEXTS.each { |t| sh, = Open3.capture2e('sh', '-c', "printf %s \"#{t.gsub(/#\{.*?\}/, '2')}\""); sh = sh.include?('ntermin') || sh.include?('yntax') ? 'a syntax error' : sh.sub(Dir.pwd, '<cwd>').sub(ENV['HOME'].to_s, '<home>')
  puts "| `` #{t} `` | #{[false, true].map { |w| r = ShellQuoting.operators(t, windows: w); r.empty? ? 'none' : r.join(' ') }.join(' | ')} | #{sh == t ? 'the same' : "`` #{sh[0, 40]} ``"} |" }
