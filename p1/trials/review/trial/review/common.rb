# Projects with a dependency that is already in place, shared by the cases
H    = Harness unless defined?( H )
MAIN = { 'src/main.c' => "int main(void){return 0;}\n" }.freeze
LIB  = ->(extra = {}, art = {}) { { plugins: { enabled: ['dependencies'] }, project: { release_build: true },
  dependencies: { deps: [{ name: 'Foo', paths: { fetch: 'third/foo', source: 'third/foo', build: 'third/foo', artifact: 'third/foo' },
    fetch: { method: :none }, artifacts: { static_libraries: ['libfoo.a'], includes: ['include/foo.h'] }.merge( art ) }.merge( extra ) ] } } }
FOO  = { 'third/foo/include/foo.h' => "int foo(void);\n", 'third/foo/foo.c' => "#include \"include/foo.h\"\nint foo(void){return 1;}\n" }.freeze
MK   = 'cd third/foo && gcc -c foo.c -o foo.o && ar rcs libfoo.a foo.o && rm foo.o'
SHOW = /SEEN|EXCEPTION|ERROR|WARNING|PASSED:|FAILED:|TESTED:|error:|undefined|multiple|Running |conflict|Ambig|More than|Generating mock/
A    = { 'src/a.h' => "int a(void);\n", 'src/a.c' => "#include \"a.h\"\n#include <string.h>\n#include \"foo.h\"\nint a(void) { return (int)strlen(\"x\") * foo(); }\n", 'test/test_a.c' => Harness.test( 'a' ) }.freeze
