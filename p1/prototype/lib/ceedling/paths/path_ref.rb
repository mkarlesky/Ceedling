# =========================================================================
#   Ceedling - Test-Centered Build System for C
#   ThrowTheSwitch.org
#   Copyright (c) 2010-26 Mike Karlesky, Mark VanderVoord, & Greg Williams
#   SPDX-License-Identifier: MIT
# =========================================================================

require 'ceedling/exceptions'
require 'ceedling/filesystem/project_paths'
require 'ceedling/filesystem/working_dir'

# PROTOTYPE, throwaway. One path and every spelling of it.
#
class PathRef

  SOURCES     = %i[config launcher directive include marker depfile list].freeze
  # Sources whose text a person wrote in a project file, an option or a directive
  AUTHORED    = %i[config launcher directive].freeze
  CONTROL     = { 'a' => "\a", 'b' => "\b", 'f' => "\f", 'n' => "\n", 'r' => "\r", 't' => "\t", 'v' => "\v" }.freeze
  C_ESCAPE    = /\\(?:([0-7]{1,3})|x([0-9A-Fa-f]+)|(.)|\z)/m
  SIMPLE      = { '\\' => '\\', '"' => '"', "'" => "'", '?' => '?' }.freeze
  INNER_CLIMB = %r{(?:\A|/)(?!\.\.?(?:/|\z))[^/]+/(?:.*/)?\.\.(?:/|\z)}

  @lock    = Mutex.new

  @reading = Mutex.new
  @reals   = {}
  @rules   = {}
  @listed  = {}
  @files   = {}
  @table   = {}
  @stats   = Hash.new( 0 )

  class << self

    attr_reader :stats

    def of(text, base: nil, source: :config)
      raise ::ArgumentError, "unknown source #{source.inspect}" unless SOURCES.include?( source )
      return new( text, intake( text.to_s, source ), base, source )
    end

    # Every directory the probe was asked about, and whether its names fold
    def probe_table = @table

    def reset
      @lock.synchronize { [@reals, @rules, @listed, @files, @table, @stats].each( &:clear ) }
    end

    # --- Intake ---

    def intake(text, source)
      text = unescape( text, source )
      text = decoded( text ) if %i[marker depfile].include?( source )
      text = text.tr( '\\', '/' ) if AUTHORED.include?( source ) || ProjectPaths::WINDOWS
      return ProjectPaths.standardize( text ) if AUTHORED.include?( source )

      return text.match?( %r{\A(?:[A-Za-z]:)?/+\z} ) ? text : text.sub( %r{(?<=.)/+\z}, '' )
    end

    def unescape(text, source)
      case source
      when :marker  then c_unescape( text )
      when :depfile then make_unescape( text )
      else text
      end
    end

    # Bytes, since an octal escape can hold one byte of a longer character
    def c_unescape(text)
      return text unless text.include?( '\\' )

      bytes = text.b.gsub( C_ESCAPE ) do |escape|
        octal, hex, simple = $1, $2, $3
        next ((octal ? octal.to_i( 8 ) : hex.to_i( 16 )) & 0xFF).chr if octal || hex
        SIMPLE[simple] || CONTROL[simple] || escape
      end
      return bytes.force_encoding( text.encoding )
    end

    # What GCC writes: 2n+1 backslashes before a space or tab stand for n and the character,
    # one alone before `#` is the escape and any before that are the name's own, `$$` is `$`
    def make_unescape(text)
      return text unless text.match?( /[\\$]/ )
      bytes = text.b.gsub( /(\\+)([ \t#])/n ) { ($2 == '#' ? $1[1..] : '\\' * ($1.length / 2)) + $2 }.gsub( '$$', '$' )
      return bytes.force_encoding( text.encoding )
    end

    # Compiler text as the file system's own encoding, where it is valid in it. Output read in
    # binary, or under LANG=C, would otherwise equal no listed path that holds such a byte.
    def decoded(text)
      return text if text.encoding == Encoding::UTF_8 && text.valid_encoding?
      utf8 = text.dup.force_encoding( Encoding::UTF_8 )
      return utf8.valid_encoding? ? utf8 : text.b
    end

    # --- Spellings ---

    # Absolute, an inner `..` taken after the link ahead of it, as the kernel takes it. The
    # text keeps its links where that gives the same directory, so a file keeps its listed name.
    def absolute(text, base: nil)
      text = File.join( base.to_s, text ) if base && !ProjectPaths.absolute?( text )
      return ProjectPaths.absolute( text ) if ProjectPaths::WINDOWS || !text.match?( INNER_CLIMB )

      text = text.tr( '\\', '/' )
      text = ProjectPaths.standardize( text ) if text.start_with?( '~' )
      at   = ProjectPaths.absolute?( text ) ? '/' : ProjectPaths.working_dir
      text.split( '/' ).each do |segment|
        next if segment.empty? || segment == '.'
        at = segment == '..' ? climb( at ) : File.join( at, segment )
      end
      return at
    end

    def climb(dir)
      above = File.dirname( dir )
      return above unless linked?( dir )
      return File.dirname( real( dir ) )
    end

    # Whether `dir` is itself a link that leads anywhere
    def linked?(dir)
      @stats[:lstat] += 1
      return File.symlink?( dir ) && File.exist?( dir )
    end

    # `absolute` with every link along its existing part followed. Each directory is asked about
    # once, and a path asks one question beyond its directory. Remembered only for a path that
    # exists, so a file, directory or link made later is read afresh.
    def real(absolute)
      known = @reals[absolute]
      return known unless known.nil?

      parent = File.dirname( absolute )
      return absolute if parent == absolute

      base  = real( parent )
      found = own_spelling( absolute, parent, base )
      return found.nil? ? below( base, parent, absolute ) : @lock.synchronize { @reals[absolute] = found.freeze }
    end

    # Where names fold, the disk alone knows the letter case it keeps. Elsewhere only a link
    # leads away from its directory. Nil for what isn't there, a link that leads nowhere included.
    def own_spelling(absolute, parent, base)
      plain = !File.lstat( absolute ).symlink? && !folds?( base )
      return plain ? below( base, parent, absolute ) : File.realpath( absolute )
    rescue ::SystemCallError
      return nil
    end

    def below(base, parent, absolute) = base == parent ? absolute : File.join( base, File.basename( absolute ) )

    # Where a path lies: its directory as it really is, and its own name. A compiler finds a
    # header by this, whether or not the name is a link.
    def place(absolute) = within( real( File.dirname( absolute ) ), absolute )

    # The one file a path names, its own link followed too. Only a link asks the disk for more.
    def file(absolute) = File.symlink?( absolute ) ? real( absolute ) : place( absolute )

    # `absolute`, a file, by its own name in `dir`, the real spelling of its directory
    def within(dir, absolute) = dir == File.dirname( absolute ) ? absolute : File.join( dir, File.basename( absolute ) )

    # What compares directories: the whole real spelling
    def directory_key(absolute) = fold( real( absolute ) )

    # The real spelling of the directory a list writes as `text`, or nil where none exists yet.
    # Remembered by its text for each working directory, once the directory exists.
    def listed_directory(text)
      # An entry only ever goes from missing to final, so reading one needs no lock
      here  = ProjectPaths.working_dir
      table = @listed[here] || @lock.synchronize { @listed[here] ||= {} }
      known = table[text]
      return known unless known.nil?

      # Tests composed side by side ask for the same directories at once, so one thread reads each
      @reading.synchronize { table[text] || read_directory( table, text, yield( text ) ) }
    end

    # A directory ready to take a name: its key with a `/` behind, and whether its names fold
    Listed = Struct.new( :head, :folds )

    def read_directory(table, text, absolute)
      dir   = real( absolute )
      entry = Listed.new( slashed( fold( dir ) ), folds?( dir ) ).freeze
      # One that isn't there yet is read afresh next time
      return @reals.key?( absolute ) ? @lock.synchronize { table[text] = entry } : entry
    end

    def slashed(dir) = dir.end_with?( '/' ) ? dir : "#{dir}/".freeze

    # The key of the file a list writes as `text`, which the block works out. Remembered once the
    # file exists, so one made later is read afresh.
    def listed_file(text, asked = text)
      here  = ProjectPaths.working_dir
      table = @files[here] || @lock.synchronize { @files[here] ||= {} }
      known = table[text]
      return known unless known.nil?

      link  = link_at( asked )
      found = yield( link )
      @lock.synchronize { table[text] = found } if link == false || (link && File.exist?( asked ))
      return found
    end

    # Whether `path` is itself a link, or nil where there is nothing
    def link_at(path)
      return File.lstat( path ).symlink?
    rescue ::SystemCallError
      return nil
    end

    # The key of an absolute spelling: the one file it names, each segment folded where the
    # directory that holds it folds. So a case-keeping directory inside a folding one keeps its
    # two names apart.
    def key(absolute) = fold( file( absolute ) )

    # A name changes only where its directory folds, so on most disks this gives the text back
    def fold(path)
      parent = File.dirname( path )
      # A drive's letter has no case of its own
      return ProjectPaths::WINDOWS ? path.downcase : path if parent == path

      rule = @rules[parent] || rule_of( parent )
      return path if !rule.folds && rule.head.nil?

      name = File.basename( path )
      return (rule.head || slashed( parent )) + (rule.folds ? name.downcase : name)
    end

    # How a directory changes the text of a path below it: its own key with a `/` behind, or nil
    # where the key is the text itself, and whether its names fold. An entry only ever goes from
    # missing to final, so reading one needs no lock.
    Rule = Struct.new( :head, :folds )

    def rule_of(dir)
      keyed = fold( dir )
      rule  = Rule.new( keyed == dir ? nil : slashed( keyed ), folds?( dir ) ).freeze
      return rule unless File.directory?( dir )
      return @lock.synchronize { @rules[dir] = rule }
    end

    # A lone name, compared by the rule of `dir`
    def fold_name(name, dir: ProjectPaths.working_dir)
      return folds?( dir ) ? name.downcase : name
    end

    # --- The case probe ---

    # Whether names in `dir` fold case. A directory that can't tell takes its parent's answer.
    # Remembered once the directory exists, so a key never changes as files land in it.
    def folds?(dir)
      known = @table[dir]
      return known unless known.nil?

      found = probe( dir )
      if found.nil?
        parent = File.dirname( dir )
        found  = parent == dir ? ProjectPaths::WINDOWS : folds?( parent )
        return found unless File.directory?( dir )
        # Another disk has a rule of its own, and a wrong `keeps` only leaves two names apart
        found = false if inherited_only?( dir, parent )
      end
      return @lock.synchronize { @table[dir] = found }
    end

    # Whether the disk opens `file` by `typed`, the end of its path in another letter case
    def opens?(file, typed)
      head = file[0, file.length - typed.length]
      return fold( place( ProjectPaths.absolute( file ) ) ) == fold( place( ProjectPaths.absolute( head + typed ) ) )
    end

    # A name past ASCII tells only where its swapped spelling swaps back, which `ß` and `ı` don't
    def swappable?(entry)
      return entry.valid_encoding? && entry.swapcase != entry && entry.swapcase.swapcase == entry
    end

    def inherited_only?(dir, parent)
      return File.stat( dir ).dev != File.stat( parent ).dev
    rescue ::SystemCallError
      return false
    end

    # The names in a directory, or nil where it can't be listed
    def children(dir)
      return Dir.children( dir )
    rescue ::SystemCallError
      return nil
    end

    # True, false, or nil where the directory isn't there or holds no name that can tell. The listing decides:
    # a swapped name that is listed beside its twin is a file of its own, even where both are
    # links to one file, hard or not. An inode alone would call that folding.
    def probe(dir)
      @stats[:probe] += 1
      names = children( dir )
      return nil if names.nil?
      name  = names.find { |entry| entry.ascii_only? && entry.swapcase != entry }
      name  = names.find { |entry| swappable?( entry ) } if name.nil?
      return nil if name.nil?
      return false if names.include?( name.swapcase )

      File.lstat( File.join( dir, name.swapcase ) )
      return true
    rescue ::Errno::ENOENT
      return false
    rescue ::SystemCallError
      return nil
    end

  end

  attr_reader :written, :source

  def initialize(written, text, base, source)
    @written, @text, @base, @source = written.to_s.dup.freeze, text, base, source
  end

  # The text after intake, as later stages take it from a marker or a dependency file: as
  # relative or absolute as the compiler wrote it, with an inner `..` taken by the `..` rule
  def spelling
    return @text unless @text.valid_encoding? && @text.match?( INNER_CLIMB )
    return ProjectPaths.absolute?( @text ) ? absolute : relative
  end

  def absolute = @absolute ||= PathRef.absolute( listed( @text ), base: @base )
  def real     = PathRef.real( absolute )
  def relative = @relative ||= ProjectPaths.relative( absolute )
  def key      = @key ||= PathRef.key( absolute )
  def to_s     = relative
  def inspect  = "#<PathRef #{relative} (written #{@written.inspect}, key #{key})>"
  def ==(other) = other.is_a?( PathRef ) && key == other.key
  alias eql? ==
  def hash = key.hash

  def build_subpath(roots: nil)
    require 'ceedling/filesystem/build_subpath'
    return BuildSubpath.encode( ProjectPaths.relative( File.dirname( real ) ), **(roots ? { roots: roots } : {}) )
  end

  private

  # Text from a compiler or a list keeps its outer spaces, which ProjectPaths trims
  def listed(text)
    return text if AUTHORED.include?( @source )
    # A list's `~/` is the home directory, as ListedPath has it. A compiler's is a directory.
    text = "./#{text}" if text.match?( @source == :list ? /\A(?:\s|[+-]:)/ : /\A(?:\s|[+-]:|~)/ )
    return text.match?( /\s\z/ ) ? "#{text}/." : text
  end

end
