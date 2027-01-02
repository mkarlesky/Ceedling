require_relative 'harness'
require_relative 'common'
AB = H.mod( 'a' ).merge( H.mod( 'b' ) ).merge( MAIN )
typo = { paths: { test: ['test/**', 'tset/**'], include: ['src/**', 'vendor/sdk/inc'] } }
H.add 'check, and other commands, with misspelled entries', files: AB, config: typo, tasks: [%w[check], %w[dumpconfig out.yml], %w[environment], %w[help], %w[test:all], %w[cppcheck:all]], keep: /./
H.add 'check, :files entry and build roots', files: AB.merge( 'x/src/q.c' => "\n" ), config: { files: { source: ['+:src/nope.c'] } }, tasks: [%w[check]], keep: /./
hook = ->( name ) { "def #{name}(*_a) = puts( 'SEEN #{name}' )\n" }
H.add 'hooks in pairs, no test matches', files: AB.merge( H.plugin( %w[pre_build pre_test_build post_test_build post_build post_error].map( &hook ).join ) ), config: H::MINE, tasks: [['test:pattern[nosuch]'], ['test:path[nosuch]'], %w[test:nosuch], %w[test:a]]
H.add 'hooks in pairs, entry names nothing', files: AB.merge( H.plugin( %w[pre_build pre_test_build post_test_build post_build post_error].map( &hook ).join ) ), config: H.merge( H::MINE, typo ), tasks: [%w[test:a]]
H.add 'hooks in pairs, a test that does not compile', files: AB.merge( 'src/a.c' => "int a(void) { return 1 }\n" ).merge( H.plugin( %w[pre_build pre_test_build post_test_build post_build post_error].map( &hook ).join ) ), config: H::MINE, tasks: [%w[test:a]]
