# Plants faults in the lookup code, one at a time, and names an example that catches each.
#
#   ruby trial/lookup/faults.rb CHECKOUT WORKDIR [REGEXP]
#
# Each fault goes into a copy of the checkout below WORKDIR. REGEXP picks faults by name.
require 'open3'; require 'fileutils'
ROOT, S, = ARGV
P='lib/ceedling/partials/partializer.rb'; T='lib/ceedling/test_invoker/test_build_planner.rb'
F = [
 ['search ignored for a missing header', P, "searched = _header_texts", "searched = nil && _header_texts"],
 ['header taken in full beside a source', P, "if config.source.filepath.nil? and _names_directory?( _module )\n      config", "if _names_directory?( _module )\n      config"],
 ['header taken in full for a bare name', P, "if config.source.filepath.nil? and _names_directory?( _module )\n      config", "if config.source.filepath.nil?\n      config"],
 ['header always kept apart', P, "if config.source.filepath.nil? and _names_directory?( _module )\n      config", "if false\n      config"],
 ['searched beside a found header', P, "    return unless config.header.filepath.nil?\n\n    searched", "    searched"],
 ['first extension only', P, "_header_texts( _module ).filter_map", "_header_texts( _module ).first( 1 ).filter_map"],
 ['trailing match counts as a join', P, "return nil unless search.joins?( text )", "return nil if search.header_candidates( text ).empty?"],
 ['path not normalized', P, "return HeaderSearch.normalized( search.header_candidates( text ).first )", "return search.header_candidates( text ).first"],
 ['text of the first extension', P, ".find { |candidate| File.extname( candidate ) == File.extname( header ) }\n    joined", ".last\n    joined"],
 ['same file by text', P, "return ProjectPaths.same?( ProjectPaths.canonical( path ), ProjectPaths.canonical( other ) )", "return path == other"],
 ['symlinks not followed', P, "return ProjectPaths.same?( ProjectPaths.canonical( path ), ProjectPaths.canonical( other ) )", "return ProjectPaths.absolute( path ) == ProjectPaths.absolute( other )"],
 ['test and mock swapped', P, "config.tests.type ? 'test a Partial of' : 'mock'", "config.tests.type ? 'mock' : 'test a Partial of'"],
 ['logged every time', P, "@loginator.log_once( message, Verbosity::COMPLAIN, LogLabels::NOTICE, cause: [:partial_header, text, header, read] )", "@loginator.log( message, Verbosity::COMPLAIN, LogLabels::NOTICE )"],
 ['test in the cause', P, "cause: [:partial_header, text,", "cause: [:partial_header, test_filepath, text,"],
 ['order claimed on a tie', P, "or ours >= theirs", "or ours > theirs"],
 ['order never claimed', P, "return nil if ours.nil? or theirs.nil? or ours >= theirs", "return nil"],
 ['order claimed with no search path', P, "ours.nil? or theirs.nil? or ours", "theirs.nil? or ours.to_i"],
 ['advice for a climbing path', P, " or read.start_with?( '../' )", ""],
 ['advice for an absolute path', P, "PathMatcher.absolute?( read ) or ", ""],
 ['advice though the lookup differs', P, "[collection.header_candidates( text ).first, joined].compact", "[joined].compact"],
 ['advice though the compiler differs', P, "[collection.header_candidates( text ).first, joined].compact", "[collection.header_candidates( text ).first].compact"],
 ['advice only for a collected header', P, "[collection.header_candidates( text ).first, joined].compact.all? { |found| _same_file?( found, read ) }", "([collection.header_candidates( text ).first, joined].compact.all? { |found| _same_file?( found, read ) } and collection.header_candidates( text ).any?)"],
 ['advice though the source is lost', P, "    return nil if config.source.filepath and @file_finder.find_source_file( name, :silent ).nil?\n", ""],
 ['advice weighs a source never used', P, "return nil if config.source.filepath and @file", "return nil if @file"],
 ['bare name gets the directory advice', P, " unless _names_directory?( _module )\n    return \"To use", " if false\n    return \"To use"],
 ['dot always advised', P, " if joined.nil?}.\"", "}.\""],
 ['dot never advised', P, " if joined.nil?}.\"", " if false}.\""],
 ['mock directive never named', P, "config.tests.type ? ['TEST', config.tests] : ['MOCK', config.mocks]", "['TEST', config.tests]"],
 ['scope left out', P, "\#{DIRECTIVE_SCOPES[functions.type]}MODULE", "MODULE"],
 ['bare directive with _AT', P, "    return \"\#{macro}(\#{_module})\" unless _names_directory?( _module )\n", ""],
 ['refuses a bare name', P, "    return unless _names_directory?(_module)\n    return unless [", "    return unless ["],
 ['refuses a source alone', P, "[config.header.filepath, config.source.filepath].compact", "[config.header.filepath].compact"],
 ['refuses a header alone', P, "[config.header.filepath, config.source.filepath].compact", "[config.source.filepath].compact"],
 ['never refuses', P, ".compact.empty?\n\n    texts", ".empty?\n\n    texts"],
 ['one extension named in the refusal', P, ".join( ' or ' )\n\n    raise", ".first\n\n    raise"],
 ['search not passed', T, "      search:        search,\n", ""],
 ['source by name kept', T, "    return named if resolved.nil?\n", "    return named\n"],
 ['no source drops the named one', T, "    return named if resolved.nil?\n", "    return nil if resolved.nil?\n"],
 ['resolved source always', T, "return [*sources, named].compact.find { |file| ProjectPaths.absolute( file.ext( '' ) ) == place } || resolved", "return resolved"],
 ['listed files not weighed', T, "[*sources, named].compact", "[named].compact"],
 ['named file not weighed', T, "[*sources, named].compact", "sources.compact"],
 ['nil not dropped', T, "[*sources, named].compact", "[*sources, named]"],
 ['paths compared as text', T, "ProjectPaths.absolute( file.ext( '' ) ) == place", "file.ext( '' ) == resolved.ext( '' )"],
]
F.select! { |f| f[0].match?( /#{ARGV[2]}/ ) } if ARGV[2]
q = Queue.new; F.each_with_index { |f, i| q << [i, f] }; 4.times { q << nil }
res = Array.new( F.size )
Array.new( 4 ) { |w| Thread.new {
  d = File.join( S, "mut#{w}" ); FileUtils.rm_rf( d ); FileUtils.mkdir_p( d )
  %w[lib spec Gemfile Gemfile.lock ceedling.gemspec vendor bin assets plugins .rspec].each { |x| FileUtils.cp_r( File.join( ROOT, x ), d ) if File.exist?( File.join( ROOT, x ) ) }
  while (item = q.pop)
    i, (name, file, a, b) = item
    full = File.join( d, file ); text = File.read( File.join( ROOT, file ) )
    if text.scan( a ).size != 1 then res[i] = "#{name} | BAD PATTERN #{text.scan( a ).size}"; next end
    File.write( full, text.sub( a ) { b } )
    out, = Open3.capture2e( { 'BUNDLE_GEMFILE' => File.join( ROOT, 'Gemfile' ) }, 'bundle', 'exec', 'rspec', 'spec/units/partials/partializer_spec.rb', 'spec/units/test_build_planner_spec.rb', '-e', 'populate_filepaths', '-e', 'extract_sources', '-e', 'resolves each Partial', chdir: d )
    failed = out.force_encoding( 'UTF-8' ).scrub.scan( /^rspec \S+ # (.*)$/ ).flatten
    res[i] = "#{name} | #{failed.empty? ? 'SURVIVED ' + out[/\d+ examples.*/].to_s : "#{failed.size}: " + failed.first.sub( /^Partializer#populate_filepaths |^TestBuildPlanner/, '' )}"
    File.write( full, text )
  end } }.each( &:join )
puts res
