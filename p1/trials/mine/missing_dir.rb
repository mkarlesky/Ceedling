# usage: ruby -I<checkout>/lib missing_dir.rb   (on a disk that folds letter case)
# A directory asked about before it exists must fold the same once it does, and drives compare as one on Windows.
require 'tmpdir'; require 'fileutils'; require 'ceedling/paths/path_ref'; require 'ceedling/paths/listed_path'
Dir.mktmpdir do |top|
  Dir.chdir( File.realpath( top ) ) do
    FileUtils.mkdir_p 'src'; File.write 'src/a.c', ''
    before = [ListedPath.key( 'src/gen/X.c' ), ListedPath.key( 'src/gen/x.c' )]
    FileUtils.mkdir_p 'src/gen'; File.write 'src/gen/X.c', ''
    after  = [ListedPath.key( 'src/gen/X.c' ), ListedPath.key( 'src/gen/x.c' )]
    puts "before: #{before.uniq.length} key(s), after: #{after.uniq.length} key(s), same key before and after: #{before == after}"
  end
end
require 'ceedling/filesystem/path_spellings'
PathRef.respond_to?( :reset ) && PathRef.reset
ProjectPaths.send( :remove_const, :WINDOWS ); ProjectPaths::WINDOWS = true
File.singleton_class.prepend( Module.new { def dirname(p, *a) = p.match?( %r{\A[A-Za-z]:/\z} ) ? p : (p.match?( %r{\A[A-Za-z]:/[^/]+\z} ) ? p[0, 3] : super) } )
puts "drives one key: #{PathRef.fold( 'c:/project/inc/a.h' ) == PathRef.fold( 'C:/Project/inc/A.h' )}"
