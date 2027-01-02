# Commit B3 alone: the new classes, the collection point still at load, Dependencies and user plugins as they are.
require_relative 'harness'
require_relative 'common'
Harness.add 'plain project', files: Harness.mod( 'a' )
Harness.add 'a dependency in place', files: FOO.merge( MAIN ).merge( A ), config: LIB[], setup: MK, tasks: [%w[test:all], %w[release]]
Harness.add 'a dependency that is built', files: FOO.merge( MAIN ).merge( A ), config: LIB[{ build: ['gcc -c foo.c -o foo.o', 'ar rcs libfoo.a foo.o'] }], tasks: [%w[test:all], %w[release]]
Harness.add 'redefine_element in setup', files: Harness.mod( 'a' ).merge( Harness.mod( 'b' ) ).merge( Harness.plugin( "def setup = @ceedling[:configurator].redefine_element( :collection_all_tests, COLLECTION_ALL_TESTS.reject { |t| t.include?( 'test_b' ) } )" ) ), config: Harness::MINE
