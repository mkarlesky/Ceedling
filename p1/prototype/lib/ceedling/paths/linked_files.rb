# =========================================================================
#   Ceedling - Test-Centered Build System for C
#   ThrowTheSwitch.org
#   Copyright (c) 2010-26 Mike Karlesky, Mark VanderVoord, & Greg Williams
#   SPDX-License-Identifier: MIT
# =========================================================================

require 'ceedling/constants'
require 'ceedling/includes/quoted_includes'
require 'ceedling/paths/listed_path'
require 'ceedling/paths/path_ref'
require 'ceedling/reportinator'

# Settles which of several links to one file a build takes.
#
# A list of files holds each link, so a plugin or an entry of the project file can take out
# either one. A build that ran each would run one test twice, or define one function twice, so
# it takes the first of them and says so where that can matter.
class LinkedFiles

  constructor :file_wrapper, :loginator

  def setup
    @told = {}
  end

  # The tests a build runs, each file once. Every test left out is told of.
  def tests(files)
    return once( files ) { |name, kept| dropped_test_message( name, kept ) }
  end

  # The sources a release compiles, each file once. One left out is told of where it may read
  # another file than the one compiled in its place, since its object then differs. `search`
  # lists the release's search paths in order.
  def sources(files, search:)
    return once( files ) do |name, kept|
      reason = parting( name, kept, search )
      reason && dropped_source_message( name, kept, reason )
    end
  end

  private

  # `files` itself where nothing is left out, which is nearly always
  def once(files)
    kept, gone = {}, []
    files.to_a.each do |file|
      key = ListedPath.key( file )
      kept.key?( key ) ? gone << [file, kept[key]] : kept[key] = file
    end
    return files if gone.empty?

    gone.each { |name, twin| tell( name, twin ) { yield( name, twin ) } }
    return kept.values
  end

  # Logs a link left out, once in a run. One path given twice leaves nothing out.
  def tell(name, twin)
    return if ListedPath.place( name ) == ListedPath.place( twin ) || @told.key?( [name, twin] )

    @told[[name, twin]] = true
    message = yield
    @loginator.log( message, Verbosity::COMPLAIN ) if message
  end

  # Why the two links may compile to different code, or nil where no reason is found. A compiler
  # looks for a quoted file beside the one that names it, then in the search paths. So the walk
  # looks the same way from each link, and goes into every file that both find as one.
  def parting(name, kept, search)
    seen  = {}
    pairs = [[name, kept]]
    until pairs.empty?
      pair = pairs.shift
      next if File.dirname( pair.first ) == File.dirname( pair.last ) || seen.key?( pair )

      seen[pair] = true
      content = @file_wrapper.read_binary( pair.first )
      return "'#{pair.first}' has an #include whose header only the compiler can find: one that a macro names, or an #include_next. Each link may read a different one." if QuotedIncludes.unquoted?( content )

      QuotedIncludes.paths( content, probes: true ).each do |text|
        found = pair.map { |file| lookup( text, file, search ) }
        next if found.none?
        return difference( text, pair, found ) unless found.all? && ListedPath.key( found.first ) == ListedPath.key( found.last )

        pairs << found
      end
    end
    return nil
  end

  # The file that a quoted path names in `file`, or nil where it is none of the project's
  def lookup(text, file, search)
    return [File.dirname( file ), *search]
      .lazy.map { |dir| File.join( dir, text ) }
      .find { |path| @file_wrapper.exist?( path ) && !@file_wrapper.directory?( path ) }
  end

  def difference(text, pair, found)
    first, last = found.map { |path| path ? "'#{path}'" : 'no file of the project' }
    return "The name \"#{text}\" in '#{pair.first}' finds #{first}. In '#{pair.last}' it finds #{last}."
  end

  def dropped_source_message(name, kept, reason)
    return Reportinator.generate_guidance(
      lead:     "This release may lack code. '#{name}' is the same file as '#{kept}', which Ceedling compiles in its place.",
      causes:   "#{link_sentence( name, kept )} #{reason}",
      options:  'To compile both, replace one link with a copy of the file.',
      headings: { causes: ['HOW THIS HAPPENS'] * 2 }
    )
  end

  def dropped_test_message(name, kept)
    return Reportinator.generate_guidance(
      lead:       "This build leaves out a test. '#{name}' is the same file as '#{kept}', which Ceedling runs in its place.",
      causes:     link_sentence( name, kept ),
      options:    ["To run both, replace one link with a copy of the file.",
                   "To run only one, leave the other out under :files ↳ :test, as in '-:#{name}'."],
      headings:   { causes: ['HOW THIS HAPPENS'] * 2 }
    )
  end

  def link_sentence(name, kept)
    real  = ProjectPaths.relative( PathRef.real( ProjectPaths.absolute( name ) ) )
    links = [name, kept].select { |file| File.symlink?( file ) }
    how   = links.length == 2 ? "both are symbolic links to '#{real}'" : "'#{links.first || name}' is a symbolic link to '#{real}'"
    return "#{how[0].upcase + how[1..]}, and Ceedling counts links to one file as one file."
  end

end
