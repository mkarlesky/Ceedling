require_relative 'harness'
require_relative 'common'
AB = H.mod( 'a' ).merge( MAIN )
C  = '@ceedling[:configurator]'
CPP = { plugins: { enabled: ['cppcheck'] }, cppcheck: { reports: ['text'], fail_build: true } }
H.add 'cppcheck, misspelled source', files: AB.merge( 'src/bug.c' => "int bug(void){ int x[2]; return x[5]; }\n" ), config: H.merge( CPP, paths: { source: ['scr/**'] } ), tasks: [%w[cppcheck:all], %w[cppcheck:bug.c], %w[cppcheck]], keep: /error|ERROR|WARNING|EXC|Running|nothing|Check/
H.add 'cppcheck, one of two source entries misspelled', files: AB.merge( 'drv/bug.c' => "int bug(void){ int x[2]; return x[5]; }\n" ), config: H.merge( CPP, paths: { source: ['src/**', 'drvv/**'] } ), tasks: [%w[cppcheck:all]], keep: /error|ERROR|WARNING|EXC|Running|nothing|Check|FAIL|find/
H.add 'cppcheck, both source entries right', files: AB.merge( 'drv/bug.c' => "int bug(void){ int x[2]; return x[5]; }\n" ), config: H.merge( CPP, paths: { source: ['src/**', 'drv/**'] } ), tasks: [%w[cppcheck:all]], keep: /error|ERROR|WARNING|EXC|Running|nothing|Check|FAIL|find/
H.add 'cppcheck, right source', files: AB.merge( 'src/bug.c' => "int bug(void){ int x[2]; return x[5]; }\n" ), config: CPP, tasks: [%w[cppcheck:all], %w[cppcheck:bug.c]], keep: /error|ERROR|WARNING|EXC|Running|nothing|Check/
libs = { 'mylib/foo.c' => "int foo(void){return 1;}\n", 'src/main.c' => "int foo(void);\nint main(void){return foo() - 1;}\n" }
mk = 'cd mylib && gcc -c foo.c -o foo.o && ar rcs libfoo.a foo.o && rm foo.*'
rel = { project: { release_build: true } }
fa = H.mod( 'a' ).merge( libs )
H.add 'libraries named in pre_release_build, release alone and after a test', files: fa.merge( H.plugin( "def pre_release_build(_t) = (PATHS_LIBRARIES << 'mylib')" ) ), config: H.merge( H::MINE, rel.merge( libraries: { release: ['foo'] } ) ), setup: mk, tasks: [%w[release], %w[clobber], %w[test:a release]]
H.add 'libraries named in pre_link_execute', files: fa.merge( H.plugin( "def pre_link_execute(h) = (PATHS_LIBRARIES << 'mylib' if h[:context] == :release)" ) ), config: H.merge( H::MINE, rel.merge( libraries: { release: ['foo'] } ) ), setup: mk, tasks: [%w[release]]
H.add 'libraries named in a task of its own', files: fa.merge( H.plugin( '', rake: "task(:sdk) { PATHS_LIBRARIES << 'mylib' }\n" ) ), config: H.merge( H::MINE, rel.merge( libraries: { release: ['foo'] } ) ), setup: mk, tasks: [%w[sdk release], %w[clobber], %w[test:a sdk release]]
