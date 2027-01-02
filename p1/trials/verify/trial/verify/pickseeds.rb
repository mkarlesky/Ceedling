require_relative 'gen'
links, edits = [], []
(1..600).each do |n|
  g = Gen.new( n )
  links << n if g.tags.include?( 'link-file' ) && g.tasks.include?( 'test:all' )
  lists = g.edits.map { |_, h, e| e[/COLLECTION_(ALL_SOURCE|RELEASE_BUILD_INPUT|ALL_TESTS|PATHS_INCLUDE)|collection_(\w+)/] .to_s.downcase }
  edits << n if lists.length > lists.uniq.length && !(g.tasks & %w[test:all release]).empty?
end
puts links.first( 6 ).join( ',' ), edits.first( 10 ).join( ',' )
