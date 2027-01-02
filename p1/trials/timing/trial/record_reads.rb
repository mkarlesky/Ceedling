# Loaded with RUBYOPT=-r<this file>. Logs each read of a collection with its caller, its phase,
# and which of :prepare and the build hooks have run. Works on any checkout, and changes none.
#
# A COLLECTION_* constant is never defined while this runs: Object.const_missing answers each
# read, so every read of a constant is seen, by name, by const_get or from inline Ruby.
# READS_LOG names the file to append to. READS_LABEL starts each line.
module ReadRecorder
  VALUES = {}
  PHASE  = []
  DONE   = []
  LOCK   = Mutex.new
  HOOKS  = %w[pre_build pre_test_build pre_release_build].freeze

  def self.phase(name)
    PHASE.push( name )
    yield
  ensure
    PHASE.pop
  end

  # The first frame outside this file and Ceedling's own plumbing for a read
  def self.caller_line
    skip  = %r{record_reads\.rb|/rake-|/rake/|<internal:|/collection_indexes?\.rb|/collectinator\.rb|/lazy_path_list\.rb}
    frame = caller_locations( 2 ).find { |loc| !loc.path.match?( skip ) }
    return '?' if frame.nil?

    "#{frame.path.sub( %r{.*/(?=(?:lib/ceedling|plugins|bin|spec)/)}, '' )}:#{frame.lineno} #{frame.label}"
  end

  def self.log(how, name)
    return if Thread.current[:recording]

    Thread.current[:recording] = true
    done = DONE.uniq
    done += ['prepare'] if defined?( Rake::Task ) && Rake::Task.task_defined?( 'prepare' ) && Rake::Task['prepare'].instance_variable_get( :@already_invoked )
    line = [ENV['READS_LABEL'], how, name, PHASE.last || 'top', done.join( '+' ), caller_line].join( "\t" )
    LOCK.synchronize { File.open( ENV.fetch( 'READS_LOG' ), 'a' ) { |f| f.puts( line ) } }
  ensure
    Thread.current[:recording] = false if line
  end

  module Hash_
    def [](key)
      ReadRecorder.log( "hash", key ) if key.to_s.start_with?( "collection_" ) && !caller_locations( 1, 1 ).first.path.match?( %r{/config/configurator} )
      super
    end
  end

  module Configurator_
    def build_accessor_methods(config, target)
      super
      config.each_key do |key|
        next unless key.to_s.start_with?( 'collection_' )

        inner = target.method( key.to_s.downcase )
        target.define_singleton_method( key.to_s.downcase ) { ReadRecorder.log( 'accessor', key ); inner.unbind.bind( self ).call }
      end
    end

    def build_global_constant(elem, value)
      return super unless elem.to_s.start_with?( 'collection_' )

      VALUES[elem.to_s.tr( '-', '_' ).upcase.to_sym] = value
    end
  end

  module Hashed
    def project_config_hash
      hash = super
      hash.singleton_class.prepend( Hash_ ) unless hash.singleton_class.include?( Hash_ )
      hash
    end
  end

  module Setup_
    def do_setup(...) = ReadRecorder.phase( 'load' ) { super }
  end

  module PluginBase
    def initialize(objects, name, root) = ReadRecorder.phase( "plugin setup #{name}" ) { super }
  end

  module Manager_
    private def execute_plugin(plugin, method, *args)
      ReadRecorder.phase( "hook #{method} #{plugin.name}" ) { super }
    end

    HOOKS.each do |hook|
      define_method( hook ) { |*args| super( *args ).tap { DONE << hook } }
    end
  end

  module Test_
    def setup_and_invoke(**args) = ReadRecorder.phase( "test pipeline #{args[:context] || :test}" ) { super }
  end

  module Release_
    def setup_and_invoke(**args) = ReadRecorder.phase( 'release pipeline' ) { super }
  end

  module Tool_
    def constants_include?(item) = VALUES.key?( item.to_s.to_sym ) || super
  end

  module Loader
    def load(file, *rest)
      return super unless file.to_s.end_with?( '.rake' )

      ReadRecorder.phase( ".rake load #{File.basename( file )}" ) { super }
    end
  end

  module RakeTask
    def execute(*args) = ReadRecorder.phase( "task body #{name}" ) { super }
  end

  module RakeRules
    def enhance_with_matching_rule(name, *rest) = ReadRecorder.phase( "rule proc #{name}" ) { super }
  end

  WRAP = { 'Setupinator' => [Setup_], 'PluginManager' => [Manager_], 'ConfiguratorBuilder' => [Configurator_], 'Configurator' => [Hashed],
           'TestInvoker' => [Test_], 'ReleaseInvoker' => [Release_], 'SystemWrapper' => [Tool_], 'Plugin' => [PluginBase],
           'Rake::Task' => [RakeTask], 'Rake::TaskManager' => [RakeRules] }.freeze

  def self.watch
    todo  = WRAP.dup
    trace = nil
    trace = TracePoint.new( :end ) do |tp|
      name = Module.instance_method( :name ).bind( tp.self ).call
      next unless (mods = todo[name])
      # A class can be reopened, as Rake::Task is, so wait until the method wrapped is there
      next unless mods.all? { |mod| (mod.instance_methods( false ) + mod.private_instance_methods( false )).all? { |m| tp.self.method_defined?( m ) || tp.self.private_method_defined?( m ) } }

      todo.delete( name )
      mods.each { |mod| tp.self.prepend( mod ) }
      trace.disable if todo.empty?
    end
    trace.enable
  end
end

class Object
  def self.const_missing(name)
    return super unless ReadRecorder::VALUES.key?( name )

    ReadRecorder.log( 'constant', name )
    ReadRecorder::VALUES[name]
  end
end

Kernel.prepend( ReadRecorder::Loader )
Object.prepend( ReadRecorder::Loader )
ReadRecorder.watch
