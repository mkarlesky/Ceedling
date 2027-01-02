# PROTOTYPE of a collection that is a PathList whose files Collectinator holds.
require 'ceedling/paths/path_list'

class CollectedList < PathList
  def initialize(key, source)
    @key    = key
    @source = source
  end

  # The PathList of whichever build runs now
  def real    = @source.list( @key )
  def frozen? = real.frozen?

  # A copy is an ordinary list
  def dup                 = PathList.new( self )
  def clone(freeze: nil)  = real.clone( freeze: freeze )

  def concat(*lists)
    @source.edit( @key ) { |list| list.concat( *lists ) }
    return self
  end

  def replace(list)
    @source.edit( @key ) { |mine| mine.replace( list ) }
    return self
  end

  def _dump(_level) = Marshal.dump( to_a )
  def self._load(text) = PathList.new( Marshal.load( text ) )

  def encode_with(coder)
    coder.tag = '!ruby/object:PathList'
    coder['paths'] = to_a
  end

  private

  def held = real.send( :held )
end
