# =========================================================================
#   Ceedling - Test-Centered Build System for C
#   ThrowTheSwitch.org
#   Copyright (c) 2010-26 Mike Karlesky, Mark VanderVoord, & Greg Williams
#   SPDX-License-Identifier: MIT
# =========================================================================

require 'monitor'
require 'ceedling/constants'
require 'ceedling/exceptions'
require 'ceedling/paths/lazy_collection'
require 'ceedling/paths/path_list'
require 'ceedling/filesystem/file_path_utils'

# PROTOTYPE. Builds every collection once for each build, right after that build's hooks, and
# freezes it until the build ends.
#
# A read before any task runs, as from a plugin's setup or a .rake file, and a read from a hook
# that runs ahead of the point, gets a preview.
class Collectinator

  constructor :configurator_builder, :configurator_paths_validator, :file_path_collection_utils, :file_wrapper, :loginator

  # Each step adds to a configuration hash, in order, since each builds on those before it
  PATH_STEPS = %i[expand_all_path_globs collect_mirror_roots collect_build_roots collect_vendor_paths collect_source_and_include_paths
                  collect_source_include_vendor_paths collect_test_support_source_include_paths collect_test_support_source_include_vendor_paths].freeze
  FILE_STEPS = %i[collect_headers collect_release_build_input collect_existing_test_build_input collect_release_artifact_extra_link_objects
                  collect_test_fixture_extra_link_objects collect_vendor_framework_sources].freeze

  # Every collection that is a PathList. Any other is an Array.
  PATH_LISTS = %i[collection_all_tests collection_all_assembly collection_all_source collection_all_headers collection_release_build_input
                  collection_existing_test_build_input collection_vendor_framework_sources].freeze
  ARRAYS     = %i[collection_mirror_roots_include collection_mirror_roots_headers collection_build_roots collection_paths_vendor
                  collection_paths_source_and_include collection_paths_source_include_vendor collection_paths_test_support_source_include
                  collection_paths_test_support_source_include_vendor collection_all_support collection_test_fixture_extra_link_objects
                  collection_release_artifact_extra_link_objects].freeze

  attr_accessor :on_point

  def setup
    @lock     = Monitor.new
    @current  = nil
    @steps    = {}
    @edits    = {}
    @warned   = {}
    @family   = :test
    @library_directories = {}
  end

  def inspect = self.class.name

  # Takes the flattened configuration and the sections the checks read, and gives each
  # collection's name its lazy stand-in
  def configure(flattened, config)
    # Copies, since a plugin may add to a list itself. Only the link reads what one adds.
    @flattened = flattened.reject { |key, _| key.to_s.start_with?( 'collection_' ) }
                          .to_h { |key, value| [key, value.is_a?( Array ) ? value.dup.freeze : value] }
    @config    = config
    @configurator_paths_validator.note_missing( config )
    paths      = @flattened.keys.select { |key| key.to_s.start_with?( 'paths' ) }.map { |key| :"collection_#{key}" }

    return (PATH_LISTS + paths + ARRAYS).to_h { |key| [key, CollectedList.new( key, self )] }
  end

  def collection?(key) = (PATH_LISTS + ARRAYS).include?( key ) || @steps.key?( key ) || @flattened&.key?( key.to_s.sub( /\Acollection_/, '' ).to_sym ) && key.to_s.start_with?( 'collection_paths' )

  # A plugin's own collection, such as cppcheck's, by a block from the configuration hash to
  # the list. It joins every set built after this.
  def add(key, &step)
    @steps[key] = step
    return CollectedList.new( key, self )
  end

  # A build of `family` runs inside the block. Its point comes when `point` is called, and its
  # lists stay frozen until the block ends. Its hooks see the disk as it is now. Afterward a
  # reader, such as a coverage report, sees what the build used.
  def build(family)
    before = [@family, @current]
    @family, @current, @preview = family, nil, nil
    yield
  ensure
    settle
    @family, @current = before
  end

  # The build has used its lists. A reader still sees them, and a change counts for later builds.
  def settle
    @preview = @current ? [@family, @current] : nil
    @current = nil
  end

  # No read in the block sets a point
  def early
    yield
  ensure
    @preview = nil
  end

  # Every .rake file is loaded, so tasks may run
  def loaded = @preview = nil

  def point? = !@current.nil?

  # The list `key` names, for the build that runs now
  def list(key)
    current = @current
    return current.fetch( key ) if current

    @lock.synchronize { preview( @family, edited: true ).fetch( key ) }
  end

  # The collection point of the build that runs now, right after its hooks
  def point
    @lock.synchronize { reach( @family ) }
  end

  # Stops on an entry that names nothing, for a task that works from the entries and has no
  # build of its own
  def confirm_entries = check_entries( :stop )

  # Something may have written files, so the next early read looks again
  def refresh
    @preview = nil
  end

  # The directories `paths` names for a link, listed once in a build. A glob of the project
  # file never reaches into the build directory, and a path that a plugin adds may lie there,
  # as a dependency's does.
  def library_directories(paths)
    @lock.synchronize do
      @library_directories[paths.dup] ||= begin
        own, added = paths.partition { |path| Array( @flattened[:paths_libraries] ).include?( path ) }
        found      = @file_path_collection_utils.method( :collect_paths )
        # Collected as one list, so each `-:` entry and the order hold, whoever wrote them
        found.( paths ) - (found.( own ) - @configurator_builder.collect_directories( @flattened, own ) - found.( added ))
      end
    end
  end

  # Static entries from each plugin, asked once as Ceedling loads
  def entries_from(entries) = @entries = entries

  # What an accessor gives: the list itself to a task, and its stand-in to an early reader
  def published(_key, lazy) = lazy

  def collection(family, key) = build( family ) { list( key ) }

  # A throwaway set from the entries and the disk as they stand. `fresh` never reuses one.
  def preview(family, edited: false, fresh: false, warn: false)
    return @preview[1] if edited && !fresh && @preview && @preview[0] == family

    plain = gather( warn: warn )
    set   = replay( plain )
    @preview = [family, set, plain] if edited
    return set
  end

  # Changes a collection before the point. What the block does to the preview, files taken out
  # and files put in, is done again to the real list.
  def edit(key)
    @lock.synchronize do
      raise CeedlingException.new( frozen_message( key ) ) if point?

      before = preview( @family, edited: true ).fetch( key )
      after  = before.dup
      answer = yield( after )
      remember( key, before, after )
      return answer
    end
  end

  # With a block, the block runs on each list as it is made
  def redefine(key, value, &filter)
    @lock.synchronize do
      # A plugin that hands the whole configuration back changes nothing
      next true if filter.nil? && value.to_a == list( key ).to_a
      raise CeedlingException.new( frozen_message( key ) ) if point?
      next (@edits[key] ||= []) << filter && refresh if filter

      remember( key, preview( @family, edited: true ).fetch( key ), value )
    end
  end

  private

  def frozen_message(key)
    return "Could not redefine #{key}. Ceedling has collected this build's files. Change a collection in a plugin's setup, or in a pre_build or pre_test_build hook."
  end

  def remember(key, before, after)
    (@edits[key] ||= []) << [before.to_a.dup.freeze, after.to_a.dup.freeze]
    @preview = nil
  end

  def reach(family)
    @loginator.lazy( Verbosity::DEBUG ) { "Collection point (#{family}): #{caller_locations.reject { |l| l.path.match?( /collectinator|lazy_collection|monitor|loginator/ ) }.first( 2 ).join( ' < ' )}" }
    trace( family ) if ENV['CEEDLING_P1_TRACE']
    set = replay( gather( warn: :stop ) )
    set.each_value { |list| list.each( &:freeze ); list.freeze }
    @current = set.freeze
    @library_directories.clear
    @on_point&.call
  end

  # Names the code that set the point, for trial/points.rb
  def trace(family)
    site = caller_locations.find { |l| !l.path.match?( /collectinator|lazy_collection|monitor|collection_index|matchinator/ ) && !(l.path.end_with?( 'config/configurator.rb' )) }
    File.open( ENV['CEEDLING_P1_TRACE'], 'a' ) { |f| f.puts( [ENV['READS_LABEL'], family, "#{site.path.sub( %r{.*/(?=(?:lib/ceedling|plugins)/)}, '' )}:#{site.lineno}"].join( "\t" ) ) }
  end

  # The files each edit took out stay out and those it put in stay in, whatever else a hook or
  # a fetch has added or removed since. The edit's own order holds where nothing changed.
  def replay(set)
    return set if @edits.empty?

    return set.merge( @edits.select { |key, _| set.key?( key ) }.to_h do |key, edits|
      list = edits.reduce( set[key].to_a ) { |files, edit| edit.is_a?( Proc ) ? edit.call( PathList.new( files ) ).to_a : again( files, *edit ) }
      [key, PathList.new( list )]
    end )
  end

  # `after`, less what has gone since. A file that came since follows the one it follows in
  # `files`, so what a plugin put first or last stays there.
  def again(files, before, after)
    kept  = after - (before - files)
    known = (kept & files).to_h { |file| [file, true] }
    came  = (files - before - after).to_h { |file| [file, true] }
    return kept if came.empty?

    ahead, follow, last = [], Hash.new { |h, k| h[k] = [] }, nil
    files.each do |file|
      if known[file] then last = file
      elsif came[file] then (last ? follow[last] : ahead) << file
      end
    end
    first = kept.index { |file| known[file] } || kept.length
    return kept[0...first] + ahead + kept[first..].flat_map { |file| known[file] ? [file, *follow.fetch( file, [] )] : [file] }
  end

  # The wider path lists, which no build's compiler searches
  WIDER = %i[collection_paths_source_and_include collection_paths_source_include_vendor collection_paths_test_support_source_include
             collection_paths_test_support_source_include_vendor].freeze

  def gather(warn:)
    check_entries( warn ) if warn
    hash = @flattened.dup
    PATH_STEPS.each do |step|
      hash.merge!( @configurator_builder.public_send( step, hash ) )
      add_plugin_entries( hash ) if step == :expand_all_path_globs
    end
    WIDER.each { |key| hash[key] = joined( hash[key], @sources ) }
    tests, list = @configurator_builder.collect_tests( hash )
    hash.merge!( tests )
    hash.merge!( @configurator_builder.collect_assembly( hash ) )
    hash.merge!( @configurator_builder.collect_source( hash, list ) )
    FILE_STEPS.each { |step| hash.merge!( @configurator_builder.public_send( step, hash ) ) }
    add_plugin_files( hash )
    @steps.each { |key, step| hash[key] = step.call( hash ) }
    return hash.select { |key, _| key.to_s.start_with?( 'collection_' ) }.transform_values { |list| list.is_a?( PathList ) ? list : PathList.new( list ) }
  end

  # A plugin's directories are collected apart, so neither a `-:` entry of the project's nor the
  # build root's own rule reaches them
  def add_plugin_entries(hash)
    @plugin_files = { include: [], source: [] }
    @sources      = []
    (@entries || []).each do |entries|
      (entries[:paths] || {}).each do |key, list|
        found = directories( list )
        hash[:"collection_paths_#{key}"] = joined( hash[:"collection_paths_#{key}"], found )
        @plugin_files[:include].concat( files_in( found, hash[:extension_header] ) ) if key == :include
      end
      @plugin_files[:include].concat( entries.dig( :files, :include ) || [] )
      found = directories( entries[:sources] || [] )
      @sources |= found
      hash[:collection_paths_release_toolchain_include] = joined( hash[:collection_paths_release_toolchain_include], found )
      @plugin_files[:source].concat( files_in( found, hash[:extension_source] ) )
    end
  end

  # A plugin's files follow the project's own, less those the project takes out and its tests
  def add_plugin_files(hash)
    headers, sources = %i[include source].map do |key|
      removed = Array( hash[:"files_#{key}"] ).reject { |entry| FilePathUtils.add_path?( entry ) }
      @file_path_collection_utils.revise_filelist( PathList.new( @plugin_files[key] ), removed )
    end
    sources -= hash[:collection_all_tests]
    hash[:collection_all_headers] += headers
    %i[collection_all_source collection_release_build_input collection_existing_test_build_input].each { |key| hash[key] += sources }
  end

  def files_in(dirs, extension) = dirs.flat_map { |dir| extension.glob_patterns( dir ) }.flat_map { |glob| @file_wrapper.directory_listing( glob ).sort }

  def directories(entries) = @file_path_collection_utils.collect_paths( entries ).select { |path| @file_wrapper.directory?( path ) }

  def joined(list, more) = PathList.new( Array( list ) + more ).to_a

  # `:stop` raises once every entry is checked, and `:list` only warns
  def check_entries(mode)
    missing = @configurator_paths_validator.check_entries( @config ) { |message| @warned.key?( message ) ? false : (@warned[message] = true) }
    raise CeedlingException.new( 'An entry of your project file names nothing. See above.' ) if missing && mode == :stop
  end

end
