# Hooks that make or remove a listed directory, and each family's check of every section
require_relative 'harness'
require_relative 'common'
K  = /Running |EXCEPTION|ERROR|WARNING|error:|entry/
HK = { plugins: { enabled: ['command_hooks'] }, project: { release_build: true } }
AB = Harness.mod( 'a' ).merge( MAIN )
sh = ->(cmd) { { executable: 'sh', arguments: ['-c', "\"#{cmd}\""] } }
Harness.add 'a hook removes a listed directory after the tests', files: AB.merge( 'gen/a_cfg.h' => "#define A 1\n" ),
  config: Harness.merge( HK, paths: { include: ['src', 'gen'] }, command_hooks: { post_test_build: sh['rm -rf gen'] } ), tasks: [%w[test:all release]], keep: K
Harness.add 'a hook of the release removes test data', files: AB.merge( 'test/support/x.h' => "\n" ),
  config: Harness.merge( HK, paths: { include: ['src'], support: ['test/support'] }, command_hooks: { pre_release_build: sh['rm -rf test/support'] } ), tasks: [%w[release]], keep: K
Harness.add 'only the release hook makes the directory', files: AB,
  config: Harness.merge( HK, paths: { include: ['src', 'gen'] }, command_hooks: { pre_release_build: sh['mkdir -p gen'] } ), tasks: [%w[test:all], %w[release test:all], %w[test:all]], keep: K
Harness.add 'a build root beside the project', files: AB, config: { project: { release_build: true, build_root: '../' + 'rv-out-VERSION' } }, tasks: [%w[test:all release], %w[clean], %w[test:a]], keep: K
