require_relative 'harness'
require_relative 'common'
# The plan has accessor and constant give one object all run long. Run with COLL=<copy of the P1b prototype with same-object.patch>.
# A plugin asks for a build path in pre_build, then a hook makes a directory with a long root.
long  = '../vendor-of-a-long-name/platform/board-support-package/drivers/inc'
C     = '@ceedling[:file_path_utils]'
body  = <<~RUBY
  def pre_build(_t) = #{C}.form_release_build_objects_filelist( ['src/a.c'] )
  def pre_test_build(_c, _t)
    dir = '#{long}'
    return if File.directory?( dir )
    require 'fileutils'
    FileUtils.mkdir_p( dir )
    File.write( dir + '/drv.h', "int drv(void);\\n" )
    File.write( dir + '/drv.c', "#include \\"drv.h\\"\\nint drv(void){return 1;}\\n" )
  end
RUBY
files = H.mod( 'a' ).merge( 'src/main.c' => "int main(void){return 0;}\n", 'test/test_drv.c' => H.test( 'drv' ) ).transform_keys { |k| "proj/#{k}" }.merge( H.plugin( body ).transform_keys { |k| "proj/#{k}" } )
conf  = H.merge( H::CONFIG, H.merge( H::MINE, paths: { source: ['src/**', long], include: ['src/**', long] } ) )
H.add 'a hook makes a long root', files: files.merge( 'proj/project.yml' => conf.to_yaml ), raw: false, keep: /Running|ERR|EXC|Compiling .*drv/, runs: 1,
  tasks: [['test:all', '--project=proj/project.yml']], versions: []
if __FILE__ == $PROGRAM_NAME
  Dir.mktmpdir do |dir|
    dir = File.realpath( dir )
    H.write( dir, H::CASES['a hook makes a long root'] )
    2.times do |i|
      out, code = H.run( ENV.fetch( 'COLL' ), File.join( dir, 'proj' ), %w[test:all], {} )
      puts "run #{i + 1}: exit #{code}", out.lines.grep( /Compiling|EXC|ERR|No such/ ).map { |l| "    #{l.strip[0, 200]}" }
      puts Dir.glob( File.join( dir, 'proj/build/**/drv.o' ) ).map { |f| "    object #{f.delete_prefix( dir )}" }, Dir.glob( File.join( dir, 'proj/build/build_roots.yml' ) ).map { |f| "    map    #{File.read( f ).lines.last.strip}" }
    end
  end
  $stdout.flush
  exit! 0
end
