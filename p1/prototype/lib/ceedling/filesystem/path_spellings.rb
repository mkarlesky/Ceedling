# =========================================================================
#   Ceedling - Test-Centered Build System for C
#   ThrowTheSwitch.org
#   Copyright (c) 2010-26 Mike Karlesky, Mark VanderVoord, & Greg Williams
#   SPDX-License-Identifier: MIT
# =========================================================================

require 'set'
require 'ceedling/filesystem/project_paths'
require 'ceedling/paths/path_ref'

# A place reached through a symlink has two spellings: as listed and as it really is.
# Collection compares places by both, and measures how far one lies below another.
module PathSpellings

  # A path as compared: Windows compares paths without regard to case
  def self.key(path)
    return ProjectPaths.absolute?( path ) ? PathRef.fold( path ) : PathRef.fold_name( path )
  end

  # Both spellings of each of `paths`, as compared, so either reaches it
  def self.of(paths)
    return Set.new( paths.flat_map { |path| PathRef.absolute( path ).then { |absolute| [absolute, PathRef.real( absolute )] } }.map { |path| key( path ) } )
  end

  # How many directories above a place, by any of `spellings` of it, the nearest one in
  # `spelled` lies: 0 for the place itself, or infinity for none
  def self.nearer(spellings, spelled)
    return Float::INFINITY if spelled.empty?

    return spellings.map { |path| distance( path, spelled ) }.min
  end

  # `paths`, found below `base`, respelled below the base's real path
  # A file that is a link keeps its own name, since the entry names the link
  def self.through_real(paths, base, file: false)
    real = file ? PathRef.place( base ) : PathRef.real( base )
    return paths if base == real

    return paths.map { |path| ProjectPaths.same?( path, base ) || ProjectPaths.starts_with?( path, "#{base}/" ) ? real + path[base.length..] : path }
  end

  def self.distance(path, spelled)
    # A key's own directories are the keys of the path's directories
    steps = 0
    path  = key( path )
    loop do
      return steps if spelled.include?( path )

      parent = File.dirname( path )
      return Float::INFINITY if parent == path

      path   = parent
      steps += 1
    end
  end
  private_class_method :distance

end
