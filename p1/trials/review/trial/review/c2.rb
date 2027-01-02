# The launcher, mixins and directives, on the code before P1. The prototypes lack these parts of P1a.
require_relative 'harness'
require_relative 'common'
AA = Harness.mod( 'a' )
DEF = ->(n) { { defines: { test: ["-DWHICH=#{n}"] } }.to_yaml }
T = { 'test/test_a.c' => Harness.test( 'a', 'WHICH', 1 ), 'mix/dev.yml' => "---\n:cmock:\n  :unity_helper_path: []\n:test_runner:\n  :cmdline_args: false\n:project:\n  :release_build: false\n:extension:\n  :executable: .dev\n",
      'mix/strict.yml' => "---\n:extension:\n  :executable: .strict\n" }
EXE = 'ls build/test/out/test/test_a 2>/dev/null; find build -name "test_a.*" | grep -E "dev|strict"'
{ 'by a link' => ['mix/site.yml', { 'mix/site.yml' => [:link, 'dev.yml'] }], 'by a second spelling' => ['./mix/dev.yml', {}] }.each do |how, (third, files)|
  Harness.add "mixins: dev, strict, dev #{how}", files: AA.merge( 'mix/dev.yml' => T['mix/dev.yml'], 'mix/strict.yml' => T['mix/strict.yml'] ).merge( files ),
    config: { mixins: { enabled: ['mix/dev.yml', 'mix/strict.yml', third], load_paths: [] } }, tasks: [%w[dumpconfig out.yml extension --no-app], %w[version]], runs: 2, between: 'grep executable out.yml > /dev/stderr; cat out.yml >> /tmp/seen.txt', keep: /rror|Merg|executable/, versions: ['before']
end
SDK = { 'vendor/cfg' => [:link, '../shared/cfg'], 'shared/cfg/keep' => "", 'vendor/p.yml' => "---\n:seen: vendor\n", 'shared/p.yml' => "---\n:seen: shared\n" }
Harness.add '--mixin=vendor/cfg/../p.yml', files: AA.merge( SDK ), tasks: [%w[dumpconfig --mixin=vendor/cfg/../p.yml out.yml seen], %w[dumpconfig --mixin=shared/p.yml o2.yml seen]], keep: /rror|Merg|Load|load/, versions: ['before']
Harness.add 'TEST_INCLUDE_PATH names a file', files: AA.merge( 'inc/x.h' => "", 'test/test_a.c' => Harness.test( 'a' ).sub( 'void setUp', "TEST_INCLUDE_PATH(\"inc/x.h\")\nvoid setUp" ) )
Harness.add 'a backslash in a comment', files: AA.merge( 'inc/x.h' => "", 'test/test_a.c' => Harness.test( 'a' ).sub( 'void setUp', "// TEST_SOURCE_FILE(\"src\\old\\uart.c\")\n/* TEST_INCLUDE_PATH(\"no\\old\") */\nvoid setUp" ) )
Harness.add 'a directive in a string', files: AA.merge( 'inc/x.h' => "", 'test/test_a.c' => Harness.test( 'a' ).sub( 'void setUp', "const char* h = \"use TEST_SOURCE_FILE(\\\"src\\\\old\\\\uart.c\\\")\";\nvoid setUp" ) )
Harness.add 'a directive split by a line continuation', files: AA.merge( 'inc/x.h' => "", 'test/test_a.c' => Harness.test( 'a' ).sub( 'void setUp', "TEST_INCLUDE_PATH(\"in\\\nc\")\nvoid setUp" ) )
