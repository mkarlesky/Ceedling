# ==================================================================#   Ceedling - Test-Centered Build System for C
#   ThrowTheSwitch.org
#   Copyright (c) 2010-26 Mike Karlesky, Mark VanderVoord, & Greg Williams
#   SPDX-License-Identifier: MIT
# ==================================================================
require 'ceedling/constants'
require 'ceedling/test_invoker/test_invoker_types'

class TestInvoker

  include TestInvokerTypes

  # The current or last run's PipelineState, nil before any run, for read-only observers
  attr_reader :state

  # -------------------------------------------------------------------------
  # Dependency injection
  # -------------------------------------------------------------------------

  constructor(
    :application,
    :plugin_manager,
    :dependinator,
    :loginator,
    :verbosinator,
    :test_pipeline_manager,
    :include_pathinator,
    :collectinator,
    :linked_files,
    :file_path_utils,
    :file_wrapper
  )

  def setup
    @state = nil
  end

  # -------------------------------------------------------------------------
  # Public API
  # -------------------------------------------------------------------------

  # Runs the test-build pipeline for the given tests. `options:` is a flat Array of
  # Symbols controlling pipeline behavior -- see TestPipelineManager for the full set
  # of recognized flags and their effect on the stage sequence.
  # `tests` may be a lambda, called once the hook has fired. It gives nil for nothing to run.
  def setup_and_invoke(tests:, context: TEST_SYM, options: [])
    @collectinator.build( :test ) { invoke( tests: tests, context: context, options: options ) }
  end

  def invoke(tests:, context:, options:)
    timestamp_s = SystemWrapper.time_stopwatch_s()
    @plugin_manager.pre_test_build( context, timestamp_s )
    PathRef.reset
    @ran = false
    begin
      run( tests: tests, context: context, options: options )
    rescue StandardError => stopped
      raise
    ensure
      @collectinator.settle
      second_hook( stopped ) { @plugin_manager.post_test_build( context, SystemWrapper.time_stopwatch_s() ) }
    end
  end

  # Whether the last build got as far as its tests
  def ran? = @ran

  # A hook's fault never hides why the build stopped
  def second_hook(stopped)
    yield
  rescue StandardError => ex
    raise if stopped.nil?
    @loginator.log( ex.message, Verbosity::ERRORS, LogLabels::EXCEPTION )
  end

  def run(tests:, context:, options:)
    @state = PipelineState.new( tests: [], testables: {}, context: context, options: options, partials_headers: [], partials_sources: [], mocks_list: [], objects_list: [], lock: Mutex.new )
    @collectinator.point
    tests = tests.call if tests.is_a?( Proc )
    return if tests.nil?

    asked = tests
    tests = @linked_files.tests( asked )
    forget_results( asked.to_a - tests.to_a, kept: tests, context: context )

    @ran = true

    # After the hook, so a header it writes is listed, and once per run, so a later run in
    # the same process lists every search path afresh
    @include_pathinator.forget_header_listings

    # `identifier: context` isolates this run's own cache file (see Dependinator#open) --
    # a plugin building its own variant of the test pipeline under a distinct context
    # (:gcov, :valgrind, ...) gets its own cache automatically, never sharing one with
    # ordinary :test runs (or another plugin's context) and never exposed to a full
    # :test run's own pruning flush evicting its entries.
    @dependinator.open( identifier: context )

    @state = PipelineState.new(
      tests:            tests,
      testables:        {},
      context:          context,
      options:          options,
      partials_headers: [],
      partials_sources: [],
      mocks_list:       [],
      objects_list:     [],
      lock:             Mutex.new
    )

    begin
      @test_pipeline_manager.run( @state )
    rescue StandardError => ex
      @application.register_build_failure
      @loginator.log( ex.message, Verbosity::ERRORS, LogLabels::EXCEPTION )
      @loginator.log_debug_backtrace( ex )
    ensure
      @dependinator.flush( refresh_dependencies: options.include?(:refresh_dependencies) )
    end
  end

  # Deletes what an earlier run of each test left, so no report counts a test this build leaves
  # out. The same glob as a test's own run uses.
  def forget_results(tests, kept:, context:)
    return if tests.empty?

    names = tests.map { |file| @file_path_utils.form_test_name( file ) } - kept.map { |file| @file_path_utils.form_test_name( file ) }
    names.each do |name|
      results = @file_path_utils.form_test_results_path( name, context: context )
      @file_wrapper.rm_f( Dir.glob( FilePathUtils.glob( results, File.basename( name ) + '.*' ) ) )
    end
  end

  def each_test_with_sources
    @state.testables.each do |test, _|
      yield( test.to_s, lookup_sources( test: test ) )
    end
  end

  def lookup_sources(test:)
    return @state.testables[test.to_sym].sources
  end

end
