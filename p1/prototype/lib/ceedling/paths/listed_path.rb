# =========================================================================
#   Ceedling - Test-Centered Build System for C
#   ThrowTheSwitch.org
#   Copyright (c) 2010-26 Mike Karlesky, Mark VanderVoord, & Greg Williams
#   SPDX-License-Identifier: MIT
# =========================================================================

require 'ceedling/paths/path_ref'
require 'ceedling/filesystem/project_paths'

# What a list of files keeps of each path: its text, and the place that text names. PathList
# and CollectionIndex share this, so they always agree on which paths are one file.
#
# Pure functions over text.
module ListedPath

  # The place and text of one path, its text frozen and spelled as given
  # `known` carries each directory's place from one path of a list to the next
  def self.of(path, known = {})
    text = text_of( path )
    raise ::ArgumentError, "#{path.inspect} is not a path" if text.nil?

    text = String.new( text ).freeze unless text.frozen?
    return [locate( text, known ), text]
  end

  # The same text for every spelling of the file `path` names, or nil for what isn't a path
  def self.place(path)
    text = text_of( path )
    return text.nil? ? nil : locate( text )
  end

  # The same text for every path that leads to one file, links included, or nil
  def self.key(path)
    text = text_of( path )
    return text.nil? ? nil : identify( text )
  end

  # The absolute path of the file `text` names. ProjectPaths trims what a project file says of
  # space at either end, or after a `+:` or `-:`, but ` a.c` and `a.c` are two files on a disk.
  # A `./` ahead and a `/.` behind name the same file, and leave no such space at an end.
  def self.absolute(text)
    text = "./#{text}" if text.match?( /\A(?:\s|[+-]:)/ )
    text = "#{text}/." if text.match?( /\s\z/ )

    return ProjectPaths.absolute( text )
  end

  # The text of a String, or of what stands for one as a Pathname and an Include do. Nil
  # for anything else.
  def self.text_of(path)
    return nameable?( path ) ? path : nil if path.is_a?( String )

    reader = [:to_path, :to_str].find { |name| path.respond_to?( name ) }
    return nil if reader.nil?

    text = path.public_send( reader )
    return text.is_a?( String ) && nameable?( text ) ? text : nil
  end

  # Whether text can name a file at all. Broken or wide encodings and a null can't be
  # resolved to a place.
  def self.nameable?(text)
    return text.valid_encoding? && text.encoding.ascii_compatible? && !text.include?( "\0" )
  end

  # A list names many files in few directories, so a plain name joins its directory's key
  # An odd text takes the long way.
  ODD_NAME = /\A(?:\.{0,2}\z|[~\s+-])|\\|\s\z/
  ODD_HEAD = /\A[~\s+-]|\\/

  def self.locate(text, known = {})
    cut  = text.rindex( '/' )
    name = cut ? text[(cut + 1)..] : text
    unless name.match?( ODD_NAME )
      head = cut ? text[0..cut] : './'
      dir  = known[head] ||= place_of( head )
      return dir.head + (dir.folds ? name.downcase : name) if dir
    end
    return PathRef.fold( PathRef.place( spelled( text ) ) )
  end

  # The key of the one file `text` names. Only a link of its own parts it from its place.
  def self.identify(text, known = {})
    asked = text.match?( %r{\A~|\\|\.\.|/\.?\z} ) ? spelled( text ) : text
    return PathRef.listed_file( text, asked ) { |link| link ? PathRef.key( spelled( text ) ) : locate( text, known ) }
  end

  def self.spelled(text) = text.include?( '..' ) ? PathRef.of( text, source: :list ).absolute : absolute( text )

  # The place of the directory written as `head`, ready to take a name, or nil for an odd one
  def self.place_of(head)
    return nil if head.match?( ODD_HEAD )
    return PathRef.listed_directory( head ) { |written| spelled( written ) }
  end

  private_class_method :nameable?, :locate, :identify, :spelled

end
