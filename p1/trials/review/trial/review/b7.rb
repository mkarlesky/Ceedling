# What users vary: bundled plugins, a YAML-only plugin, a prefix, a build root elsewhere, several builds in one run
require_relative 'harness'
require_relative 'common'
AB = Harness.mod( 'a' ).merge( Harness.mod( 'b' ) ).merge( MAIN )
ALL = /Running |exit|EXCEPTION|ERROR|WARNING|PASSED:|FAILED:|error:|Compil|Link|SEEN|lines executed/i
pl = ->(*n) { { plugins: { enabled: n }, project: { release_build: true } } }
Harness.add 'gcov then release then test', files: AB, config: pl['gcov'], tasks: [%w[gcov:all release test:all], %w[test:a gcov:b]], runs: 2, keep: ALL
Harness.add 'sanitize and test', files: AB, config: pl['sanitize'], tasks: [%w[sanitize:all test:all], %w[sanitize:a]], keep: ALL
Harness.add 'fff and mocks', files: AB.merge( 'test/test_c.c' => "#include \"unity.h\"\n#include \"c.h\"\n#include \"mock_b.h\"\nvoid setUp(void) {}\nvoid tearDown(void) {}\nvoid test_c(void) { b_fake.return_val = 4; TEST_ASSERT_EQUAL_INT(4, c()); }\n", 'src/c.h' => "int c(void);\n", 'src/c.c' => "#include \"c.h\"\n#include \"b.h\"\nint c(void){return b();}\n" ), config: pl['fff'], runs: 2, keep: ALL
Harness.add 'a prefix', files: AB.reject { |k, _| k.start_with?( 'test/' ) }.merge( 'test/check_a.c' => Harness.test( 'a' ), 'test/test_helper.c' => "int helper(void){return 1;}\n" ), config: { project: { test_file_prefix: 'check_' } }, tasks: [%w[test:all], %w[test:a], %w[test:check_a], %w[files:test files:source]], runs: 2, keep: ALL
Harness.add 'a build root beside the project', files: AB, config: Harness.merge( pl['gcov'], project: { build_root: '../out-of-tree-rv' } ), tasks: [%w[test:all release], %w[clean], %w[test:a]], keep: ALL
Harness.add 'a YAML plugin that adds paths', files: AB.merge( 'plugins/more/config/more.yml' => "---\n:paths:\n  :include: [more/inc]\n  :source: [more/src]\n:files:\n  :source: ['-:src/b.c']\n", 'more/inc/m.h' => "", 'more/src/m.c' => "int m(void){return 1;}\n" ), config: { plugins: { load_paths: ['plugins'], enabled: ['more'] } }, tasks: [%w[test:a], %w[files:source files:header paths:include]], keep: /./
Harness.add 'globs with -:', files: AB.merge( 'src/old/x.c' => "int x(void){return 1}\n", 'src/old/keep/y.c' => "int y(void){return 1;}\n", 'src/z_gen.c' => "int z(void){return 1}\n" ),
  config: Harness.merge( pl[], paths: { source: ['src/**', '-:src/old', '+:src/old/k*'], include: ['src/*'] }, files: { source: ['-:src/*_gen.c', '+:src/old/keep/y.c'] } ), tasks: [%w[test:all release], %w[files:source], %w[paths:source paths:include]], keep: /./
Harness.add 'summary, clean, clobber, module', files: AB, config: pl['module_generator'], tasks: [%w[test:all summary], %w[clean test:a], %w[clobber test:all], %w[module:create[q]], %w[test:q], %w[module:destroy[q] test:all]], keep: ALL
