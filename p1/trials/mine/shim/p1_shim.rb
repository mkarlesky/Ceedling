# Gives each class whose constructor gained a dependency one that works, where a spec passes none
module P1Shim
  PASS = Struct.new( :x ) { def build(_f) = yield; def point = nil; def refresh = nil; def settle = nil }
  LIBS = Struct.new( :utils ) { def library_directories(paths) = utils.collect_paths( paths ) }
  def self.extend_new(klass, &more)
    klass.singleton_class.prepend( Module.new { define_method( :new ) { |h = nil, *r, **k| h = (h || {}).merge( k ); super( more.call( h ).merge( h ) ) } } )
  end
  def self.from(builder) = { file_path_collection_utils: builder.instance_variable_get( :@file_path_collection_utils ), file_wrapper: builder.instance_variable_get( :@file_wrapper ) }
  def self.collectinator(h)
    require 'ceedling/paths/collectinator'
    builder = h[:configurator_builder]
    return PASS.new unless builder.class.name == 'ConfiguratorBuilder'
    Collectinator.new( { configurator_builder: builder, configurator_paths_validator: h[:configurator_setup].instance_variable_get( :@configurator_paths_validator ), loginator: h[:loginator] } )
  end
  LINKS = Struct.new( :x ) { def tests(files) = files; def sources(files, search: nil) = files }
  DONE = {}
end
TracePoint.new( :end ) do |tp|
  name = Module.instance_method( :name ).bind_call( tp.self )
  next unless %w[Configurator Collectinator TestInvoker ReleaseInvoker LibraryResolver ReleaseBuildPlanner].include?( name ) && !P1Shim::DONE[name]
  P1Shim::DONE[name] = true
  case name
  when 'Configurator'  then P1Shim.extend_new( tp.self ) { |h| h.key?( :collectinator ) ? {} : { collectinator: P1Shim.collectinator( h ) } }
  when 'Collectinator' then P1Shim.extend_new( tp.self ) { |h| h.key?( :file_wrapper ) ? {} : P1Shim.from( h[:configurator_builder] ) }
  when 'LibraryResolver' then P1Shim.extend_new( tp.self ) { |h| { collectinator: P1Shim::LIBS.new( h[:file_path_collection_utils] ) } }
  when 'ReleaseBuildPlanner' then P1Shim.extend_new( tp.self ) { { linked_files: P1Shim::LINKS.new } }
  when 'TestInvoker' then P1Shim.extend_new( tp.self ) { { collectinator: P1Shim::PASS.new, linked_files: P1Shim::LINKS.new, file_path_utils: nil, file_wrapper: nil } }
  else P1Shim.extend_new( tp.self ) { { collectinator: P1Shim::PASS.new } }
  end
end.enable
