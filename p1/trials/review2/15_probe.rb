# The case probe on a Linux disk that keeps letter case. Run as: ruby -I <tree>/lib 15_probe.rb <empty dir>
require 'fileutils'
require 'ceedling/paths/path_ref'
require 'ceedling/paths/path_list'
root = File.realpath( ARGV[0] )
Dir.chdir( root )
def dir(name, *files) = FileUtils.mkdir_p( name ).then { files.each { |f| File.write( "#{name}/#{f}", '' ) } }
dir 'empty'; dir 'digits', '1', '2'; dir 'one', 'a.c'; dir 'twins', 'a.c'; File.symlink( 'a.c', 'twins/A.c' )
dir 'hard', 'a.c'; File.link( 'hard/a.c', 'hard/A.C' ); dir 'sharp', 'ß'; dir 'greek', 'σ', 'ς', 'Σ'; dir 'turk', 'ı'
dir 'bytes', "\xE9.c".b; dir 'locked', 'a.c'; dir 'search_only', 'a.c'
dir 'dangling'; File.symlink( 'nowhere', 'dangling/a.c' ); File.symlink( 'nowhere', 'dangling/A.C' )
dir 'late'
FileUtils.chmod( 0o000, 'locked' ); FileUtils.chmod( 0o311, 'search_only' )
Process::UID.change_privilege( 1000 ) if Process.uid.zero? && ENV['DROP']
%w[empty digits one twins hard sharp greek turk bytes locked search_only dangling late missing missing/below].each do |d|
  PathRef.reset
  first = (PathRef.folds?( "#{root}/#{d}" ) rescue $!.class)
  puts "#{d.ljust( 14 )} folds? #{first}"
end
%w[/ /proc /proc/self /sys /dev /tmp /etc /usr/bin /home].each { |d| PathRef.reset; puts "#{d.ljust( 14 )} folds? #{PathRef.folds?( d )}" }
list = PathList.new( ['twins/a.c', 'twins/A.c', 'one/a.c', 'one/A.c'] )
puts "list: #{list.to_a}  names: #{list.names.map( &:first )}"
# many threads make twins while others probe
seen = Hash.new( 0 )
400.times do |i|
  d = "#{root}/race#{i}"; (Dir.mkdir( d ) rescue break)
  w = Thread.new { File.write( "#{d}/a.c", '' ); File.write( "#{d}/A.C", '' ) }
  seen[PathRef.folds?( d )] += 1; w.join
  seen[:"then_#{PathRef.folds?( d )}"] += 1
end
puts "race: #{seen}"
