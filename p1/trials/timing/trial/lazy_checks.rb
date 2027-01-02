# Step 4. Runs one table of operations against today's list, the prototype's list that fills
# itself, a proxy in front of a PathList, an Array that fills itself, and a proxy in front of an
# Array. Each operation runs on a fresh, unfilled stand-in.
#   ruby trial/lazy_checks.rb
$LOAD_PATH.unshift( File.expand_path( '../lib', __dir__ ) )
require 'rake'
require 'yaml'
require 'ceedling/filesystem/project_paths'
require 'ceedling/filesystem/working_dir'
require 'ceedling/paths/lazy_collection'
require 'ceedling/paths/collection_indexes'

FILES = %w[src/a.c src/b.c].freeze

class Source
  attr_reader :fills

  def initialize(make, delay: 0) = (@make, @delay, @fills, @lock = make, delay, 0, Monitor.new)
  def list(_key) = @lock.synchronize { @list ||= (sleep( @delay ); @fills += 1; @make.call.freeze) }
  def edit(_key) = raise( FrozenError, 'refused' )
end

# An Array subclass whose methods fill it first
class FillingArray < Array
  def self.over(source) = new.tap { |list| list.instance_variable_set( :@source, source ) }
  (Array.public_instance_methods( false ) - %i[replace frozen? object_id]).each do |name|
    define_method( name ) { |*args, **opts, &block| fill; super( *args, **opts, &block ) }
  end
  def fill = (@filled ||= begin; @filled = true; Array.instance_method( :replace ).bind( self ).call( @source.list( :x ) ); true; end)
end

PATHS = -> { PathList.new( FILES ) }
ARRAY = -> { FILES.dup }
KINDS = {
  'PathList today'         => [PATHS, ->(s) { s.list( :x ) }],
  'PathList that fills'    => [PATHS, ->(s) { LazyCollection::List.new( :x, s ) }],
  'proxy for a PathList'   => [PATHS, ->(s) { LazyCollection::Proxy.new( :x, s ) }],
  'Array today'            => [ARRAY, ->(s) { s.list( :x ) }],
  'Array that fills'       => [ARRAY, ->(s) { FillingArray.over( s ) }],
  'proxy for an Array'     => [ARRAY, ->(s) { LazyCollection::Proxy.new( :x, s ) }]
}.freeze

CHECKS = {
  'each'                    => ->(l, _) { found = []; l.each { |f| found << f }; found },
  'map'                     => ->(l, _) { l.map( &:upcase ) },
  'list + [c]'              => ->(l, _) { (l + ['c']).to_a },
  '[c] + list'              => ->(l, _) { ['c'] + l },
  'list - [a]'              => ->(l, _) { (l - ['src/a.c']).to_a },
  '[a, c] - list'           => ->(l, _) { ['src/a.c', 'c'] - l },
  'list == plain'           => ->(l, r) { l == r },
  'plain == list'           => ->(l, r) { r == l },
  'Array == list'           => ->(l, _) { FILES.dup == l },
  'PathList.new( list )'    => ->(l, _) { PathList.new( l ).to_a },
  'PathList + list'         => ->(l, _) { (PathList.new( ['c'] ) + l).to_a },
  'is_a?( PathList )'       => ->(l, _) { l.is_a?( PathList ) },
  'PathList === list'       => ->(l, _) { PathList === l },
  'is_a?( Array )'          => ->(l, _) { l.is_a?( Array ) },
  'Array === list (case)'   => ->(l, _) { Array === l },
  'respond_to?( :to_ary )'  => ->(l, _) { l.respond_to?( :to_ary ) },
  'splat'                   => ->(l, _) { [*l] },
  'splat as arguments'      => ->(l, _) { ->(*a) { a }.call( *l ) },
  'first, second = list'    => ->(l, _) { a, b = l; [a, b] },
  'Array( list )'           => ->(l, _) { Array( l ).to_a },
  '[list].flatten'          => ->(l, _) { [l].flatten },
  '[].concat( list )'       => ->(l, _) { [].concat( l ) },
  '[c].zip( list )'         => ->(l, _) { ['c'].zip( l ) },
  '[c].product( list )'     => ->(l, _) { ['c'].product( l ) },
  '[c] | list'              => ->(l, _) { ['c'] | l },
  'join'                    => ->(l, _) { l.join( ',' ) },
  '[list].join'             => ->(l, _) { [l].join( ',' ) },
  'to_s'                    => ->(l, _) { l.to_s },
  'interpolation'           => ->(l, _) { "#{l}" },
  'inspect'                 => ->(l, _) { l.inspect },
  'ext'                     => ->(l, _) { l.ext( '.o' ).to_a },
  'to_yaml'                 => ->(l, _) { l.to_yaml.length > 400 ? 'long' : l.to_yaml },
  '{ x: list }.to_yaml'     => ->(l, _) { { x: l }.to_yaml.length > 400 ? 'long' : { x: l }.to_yaml },
  'Marshal round trip'      => ->(l, _) { Marshal.load( Marshal.dump( l ) ).to_a },
  'dup, then <<'            => ->(l, _) { (l.dup << 'c').to_a },
  'clone is frozen'         => ->(l, _) { l.clone.frozen? },
  'hash key, both ways'     => ->(l, r) { [{ l => 1 }[r], { r => 1 }[l]] },
  'frozen?'                 => ->(l, _) { l.frozen? },
  '<< after the point'      => ->(l, _) { l << 'c' },
  'class'                   => ->(l, _) { l.class.name },
  'sort.first'              => ->(l, _) { l.sort.first },
  'CollectionIndexes.of'    => ->(l, _) { CollectionIndexes.new.of( l ).files.to_a },
  'JSON / to_a.length'      => ->(l, _) { l.to_a.length },
  'File.exist?( *list )'    => ->(l, _) { l.any? { |f| File.exist?( f ) } },
  'two threads, one fill'   => lambda { |l, _| Array.new( 8 ) { Thread.new { l.map( &:to_s ).size } }.map( &:value ).uniq }
}.freeze

def outcome
  yield.inspect.sub( /0x\h+/, "0x" )
rescue NoMethodError, TypeError, ArgumentError, FrozenError, NameError => e
  "#{e.class}: #{e.message.lines.first.strip[0, 60]}"
end

rows = CHECKS.map do |name, check|
  [name] + KINDS.map do |_kind, (make, wrap)|
    source = Source.new( make, delay: name.include?( 'threads' ) ? 0.02 : 0 )
    answer = outcome { check.call( wrap.call( source ), make.call ) }
    name.include?( 'threads' ) ? "#{answer}, #{source.fills} fill" : answer
  end
end
puts "| Operation | #{KINDS.keys.join( ' | ' )} |", "|#{' --- |' * (KINDS.size + 1)}"
rows.each do |name, *found|
  cells = found.each_with_index.map { |text, i| [0, 3].include?( i ) ? text : (text == found[i < 3 ? 0 : 3] ? 'same' : "**#{text}**") }
  puts "| #{name} | #{cells.map { |c| c.gsub( "#{Dir.pwd}/", '$P/' ).gsub( '|', '\|' ).gsub( "\n", '⏎' ) }.join( ' | ' )} |"
end
