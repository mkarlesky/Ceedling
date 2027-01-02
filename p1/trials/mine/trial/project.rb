# Makes a small project in a directory and runs a checkout's Ceedling on it.
#
#   PROTO=<checkout> BASE=<checkout> ruby trial/<script>.rb
require 'fileutils'
require 'open3'
require 'tmpdir'
require 'yaml'
require 'timeout'

module Trial
  PROTO = ENV['PROTO'] || File.expand_path( '..', __dir__ )
  BASE  = ENV['BASE']

  def self.versions = { 'before' => BASE, 'after' => PROTO }.compact

  CONFIG = {
    project: { build_root: 'build', use_mocks: true, use_test_preprocessor: :none, test_file_prefix: 'test_', use_backtrace: :none },
    plugins: { enabled: [] },
    paths: { test: ['test/**'], source: ['src/**'], include: ['src/**'], support: [], libraries: [] },
    cmock: { mock_prefix: 'mock_' }
  }.freeze

  TEST = ->(mod) { "#include \"unity.h\"\n#include \"#{mod}.h\"\nvoid setUp(void) {}\nvoid tearDown(void) {}\nvoid test_#{mod}(void) { TEST_ASSERT_EQUAL_INT(1, #{mod}()); }\n" }

  # A module of a source, its header and its test
  def self.mod(name, src: 'src', test: 'test')
    return { "#{src}/#{name}.c" => "#include \"#{name}.h\"\nint #{name}(void) { return 1; }\n", "#{src}/#{name}.h" => "int #{name}(void);\n" }
           .merge( test ? { "#{test}/test_#{name}.c" => TEST.call( name ) } : {} )
  end

  def self.main(*mods) = { 'src/main.c' => "#{mods.map { |m| "#include \"#{m}.h\"\n" }.join}int main(void) { return #{(['0'] + mods.map { |m| "#{m}() - 1" }).join( ' + ' )}; }\n" }

  def self.merge(base, more)
    return base.merge( more ) { |_, a, b| a.is_a?( Hash ) && b.is_a?( Hash ) ? merge( a, b ) : b }
  end

  def self.write(dir, files, config = {}, raw: nil)
    files.each do |path, text|
      full = File.join( dir, path )
      FileUtils.mkdir_p( File.dirname( full ) )
      path.end_with?( '/' ) ? FileUtils.mkdir_p( full ) : File.write( full, text )
    end
    File.write( File.join( dir, 'project.yml' ), raw || merge( CONFIG, config ).to_yaml )
  end

  ENV_CLEAN = { 'LC_ALL' => 'C.UTF-8', 'RUBYOPT' => nil, 'BUNDLE_GEMFILE' => nil, 'RUBYLIB' => nil }.freeze

  # [output, exit code]
  # Output is read as UTF-8 whatever the host's locale
  def self.run(ced, dir, *args, env: {})
    out, status = Open3.capture2e( ENV_CLEAN.merge( 'WHICH_CEEDLING' => ced ).merge( env ), 'ruby', File.join( ced, 'bin/ceedling' ), *args, chdir: dir )
    return out.force_encoding( 'UTF-8' ).scrub, status.exitstatus
  end

  # Runs the block once for each job, in as many threads as there are processors
  def self.each_parallel(jobs, threads: Integer( ENV['JOBS'] || Etc.nprocessors ))
    queue   = Queue.new
    results = Array.new( jobs.size )
    jobs.each_with_index { |job, index| queue << [job, index] }
    queue.close
    Array.new( threads ) { Thread.new { while (item = queue.pop); results[item.last] = yield( item.first ); end } }.each( &:join )
    return results
  end

  # Output with what changes from run to run taken out
  def self.stable(text)
    return text.gsub( /\e\[[\d;]*m/, '' ).gsub( /(completed in|in) [\d.]+ (?:milli)?seconds?/, '\1 N' ).gsub( /\d+(\.\d+)? (milliseconds|seconds|ms)/, 'N' )
  end
end
require 'etc'
