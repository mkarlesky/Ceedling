# The link a second build's hook moves, in P1b
require_relative 'harness'
require_relative 'common'
v = ->(n) { { "v#{n}/hal.h" => "int hal(void);\n", "v#{n}/hal.c" => "#include \"hal.h\"\nint hal(void){return 1;}\n" } }
Harness.add 'the second build moves a link', files: v[1].merge( v[2] ).merge( 'src/cur' => [:link, '../v1'], 'test/test_hal.c' => Harness.test( 'hal' ) ).merge( Harness.plugin( "def pre_test_build(c, _t) = system( \"ln -sfn ../v\#{c == :gcov ? 2 : 1} src/cur\" )" ) ),
  config: Harness.merge( Harness::MINE, plugins: { enabled: %w[mine gcov] }, paths: { source: ['src/cur'], include: ['src/cur'] } ), tasks: [%w[test:all gcov:all]], runs: 2, keep: /Running |EXC|ERR|error:|executed/
