# Step 4, in a real build. A tool's hash argument, its `${1}`, and inline Ruby that name a collection.
#   BASE=<checkout> ruby trial/tool_arguments.rb
require_relative 'project'

FILES = Trial.mod( 'a' ).merge( Trial.mod( 'b' ) ).merge( 'inc/z.h' => '', 'plugins/show/lib/show.rb' => <<~RUBY )
  require 'ceedling/plugins/plugin'
  class Show < Plugin
    def post_build(_time)
      tool = TOOLS_SHOW
      [[], [COLLECTION_PATHS_INCLUDE], [COLLECTION_ALL_SOURCE], [COLLECTION_ALL_SUPPORT]].zip( [TOOLS_SHOW, TOOLS_ONE, TOOLS_ONE, TOOLS_ONE] ).each do |args, show|
        puts "SHOW \#{@ceedling[:tool_executor].build_command_line( show, [], *args )[:line]}"
      end
    end
  end
RUBY
CONFIG = {
  plugins: { load_paths: ['plugins'], enabled: ['show'] }, paths: { include: ['src/**', 'inc'] },
  tools: {
    show: { executable: 'echo', arguments: [{ '-I$' => 'COLLECTION_PATHS_INCLUDE' }, { '-s$' => 'COLLECTION_ALL_SOURCE' }, '-x #{COLLECTION_ALL_SOURCE}', '-y #{COLLECTION_PATHS_INCLUDE}', '-z #{COLLECTION_PATHS_INCLUDE.join( %q(;) )}'] },
    one: { executable: 'echo', arguments: ['-I"${1}"'] }
  }
}.freeze

Trial.each_parallel( Trial.versions.to_a ) do |name, ced|
  Dir.mktmpdir do |dir|
    Trial.write( dir, FILES, CONFIG )
    out, code = Trial.run( ced, dir, '--ruby-replacement', 'test:all' )
    out, code = Trial.run( ced, dir, 'build', '--ruby-replacement', 'test:all' ) unless out.include?( 'SHOW' )
    ["== #{name}, exit #{code}", *out.lines.grep( /SHOW|EXCEPTION/ )]
  end
end.each { |lines| puts lines }
