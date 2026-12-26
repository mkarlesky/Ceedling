# Loaded into a trial build with `ruby -r`. Writes the files each Partial module resolved to,
# one line of JSON for each module, to the file $LOOKUP_DUMP names.
require 'json'

module LookupDump
  def populate_filepaths(configs, **options)
    super.each do |name, config|
      searched = config.header.respond_to?( :searched_filepath ) ? config.header.searched_filepath : nil
      line = JSON.generate( module: name, header: config.header.filepath, source: config.source.filepath, searched: searched )
      File.open( ENV.fetch( 'LOOKUP_DUMP' ), 'a' ) { |file| file.puts( line ) }
    end
  end
end

TracePoint.new( :end ) { |point| point.self.prepend( LookupDump ) if point.self.is_a?( Class ) && point.self.name == 'Partializer' }.enable
