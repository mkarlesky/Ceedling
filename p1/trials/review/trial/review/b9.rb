# Operator characters and edits by a user's own task
require_relative 'harness'
require_relative 'common'
AB = Harness.mod( 'a' ).merge( Harness.mod( 'b' ) )
K9 = /Running |EXCEPTION|ERROR|WARNING|error:|Could not/
Harness.add 'a -: entry with $', files: AB.merge( 'src/a$HOME/x.c' => "int x\n", 'src/`id`/y.h' => "\n" ), config: { paths: { source: ['src/**', '-:src/a$HOME', '-:src/`id`'], include: ['src'] } }, keep: K9
Harness.add 'an entry with $ that is used', files: AB.merge( 'src/a$HOME/x.c' => "int x(void);\nint x(void){return 1;}\n" ), config: { project: { release_build: true } }, tasks: [%w[test:all], %w[release]], keep: K9
Harness.add 'own task edits, then builds', files: AB.merge( MAIN ).merge( 'extra/test_c.c' => Harness.test( 'a' ).gsub( 'test_a', 'test_c' ) ).merge( Harness.plugin( '', rake: "task :more do\n  COLLECTION_ALL_TESTS << 'extra/test_c.c'\n  @ceedling[:test_invoker].setup_and_invoke( tests: COLLECTION_ALL_TESTS )\nend\n" ) ),
  config: Harness::MINE, tasks: [%w[more], %w[test:a more]], keep: K9
Harness.add 'a hook of the plugin adds a source for the release alone', files: AB.merge( MAIN ).merge( 'extra/c.c' => "int c(void){return 1;}\n" ).merge( Harness.plugin( "def pre_release_build(_t) = (COLLECTION_RELEASE_BUILD_INPUT << 'extra/c.c')" ) ),
  config: Harness.merge( Harness::MINE, project: { release_build: true } ), tasks: [%w[test:a release]], keep: /#{K9}|Compiling c/
Harness.add 'a custom :paths list', files: AB.merge( 'assets/x/f.txt' => "" ).merge( Harness.plugin( "def pre_test(_t) = puts( \"SEEN \#{COLLECTION_PATHS_MYLIST.to_a}\" )" ) ), config: Harness.merge( Harness::MINE, paths: { mylist: ['assets/**'] } ), tasks: [%w[test:a]], keep: /#{K9}|SEEN/
Harness.add 'a hook of the plugin appends unless the list has it', files: AB.merge( 'inc2/i.h' => "" ).merge( Harness.plugin( "def pre_test_build(_c, _t) = (COLLECTION_PATHS_INCLUDE << 'inc2' unless COLLECTION_PATHS_INCLUDE.include?( 'inc2' ))" ) ), config: Harness::MINE, tasks: [%w[test:a test:b]], keep: K9
