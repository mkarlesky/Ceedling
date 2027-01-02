# What happens when a dependency's :source directory is on the compiler's search path.
# Listing the directory under :include gives the same -I.
require_relative 'project'
BARE = "ruby -e \"File.write('x.h', 'int x(void);'); File.write('x.c', 'int x(void) { return 1; }')\""
DEP = { name: 'x', paths: { fetch: 'third/x', source: 'third/x', build: 'third/x', artifact: 'third/x' }, fetch: { method: :none }, build: [BARE], artifacts: { includes: ['include/x.h'], source: ['./'] } }.freeze
def config(more) = Trial.merge( { dependencies: { deps: [DEP.merge( build: [] )] }, plugins: { enabled: ['dependencies'] }, project: { release_build: true } }, more )
FILES = Trial.mod( 'a' ).merge( Trial.main( 'a' ) ).merge(
  'src/a.c' => "#include <string.h>\n#include \"a.h\"\nint a(void) { return strlen( \"1\" ) == 1; }\n",
  'src/conf.h' => "#define MINE 1\n", 'src/b.c' => "#include \"b.h\"\n#include \"conf.h\"\nint b(void) { return MINE; }\n", 'src/b.h' => "int b(void);\n", 'test/test_b.c' => Trial::TEST.call( 'b' ),
  'third/x/include/x.h' => "int x(void);\n", 'third/x/x.c' => "int x(void) { return 1; }\n",
  'third/x/string.h' => "/* the dependency's own */\nint my_len(const char *);\n" ).freeze
{ 'as today' => {}, 'the :source directory on -I' => { paths: { include: ['third/x', 'src/**'] } }, 'last on -I' => { paths: { include: ['src/**', 'third/x'] } } }.each do |name, more|
  Dir.mktmpdir do |dir|
    Trial.write( dir, FILES, config( more ) )
    out, code = Trial.run( Trial::BASE, dir, 'test:all', 'release' )
    puts "## #{name}: exit #{code}", out.lines.grep( /PASS|FAIL|error:|warning:|EXCEPTION/ ).first( 6 ).map { |l| "    #{l}" }
  end
end
