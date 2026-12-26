# Generates small, valid C projects that use Partials, and predicts what each of their tests must see.
#
# A project comes from a seed and an index alone. The model decides each module's files, each test's directives
# and the project's settings. It then works out, for every call a test makes, the value, the function bodies
# that run and the mocks that answer. Numbers that depend on macros, conditionals and type sizes are not
# predicted here. A plain compile of the module's own source gives them, with no Ceedling involved (see Plain).
# A project whose sources don't compile plainly is thrown away and another is drawn.
require 'set'; require 'open3'; require 'fileutils'; require 'yaml'

module Campaign
  class Unresolved < StandardError
    attr_reader :caller_fn, :callee
    def initialize(caller_fn, callee) = (@caller_fn, @callee = caller_fn, callee; super("#{caller_fn&.name} -> #{callee.name}"))
  end
  class Reject < StandardError; end

  Fn  = Struct.new(:mod, :name, :kind, :shape, :tag, :reads, :calls, :conf, :deco, :mockval, :feed, keyword_init: true)
  Var = Struct.new(:mod, :name, :kind, :init, :qual, :fn, :given, :form, keyword_init: true) do
    def read = { box: "#{name}.n", table: "#{name}[1]" }.fetch(form, name)
  end
  Mod = Struct.new(:idx, :name, :prefix, :dir_h, :dir_c, :guard, :guard_name, :comment, :id, :setting, :ask, :type, :fns, :vars,
                   :inc_h, :inc_c, :own_place, :macros_first, :role, :test_type, :test_cfg, :mock_type, :mock_cfg, :sel, :mocked, :asm,
                   :gather, :preset, :hand, :at, :fwd, :same, keyword_init: true) do
    def h = dir_h && "#{dir_h}/#{name}.h"
    def c = dir_c && "#{dir_c}/#{name}.c"
    def up = prefix.upcase
    def guarded? = !%i[pragma none].include?(guard)
    def tref = { struct_tag: "struct #{prefix}_s", enum_tag: "enum #{prefix}_e" }.fetch(type, "#{prefix}_t")
    def sized? = type && type != :opaque
    def conf = [id && "#{up}_ID", ask && "#{up}_WIDTH", sized? && "(int)sizeof(#{tref})"].select { |x| x }
    def tested? = %i[test both].include?(role)
    def hash = idx.hash
    def eql?(other) = equal?(other)
  end

  NAMES = %w[uart tmr motor ctl ring log lock fix sensor adc cfg queue led bus spi dma].freeze
  SUBS  = %w[core drv hal ui net io].freeze

  # Compiles a module's own source with plain gcc, the project's search paths and defines, and reads
  # constants back from the assembly
  class Plain
    def initialize(dir, search, defines) = (@dir, @flags = dir, search.map { |s| "-I#{s}" } + defines.map { |d| "-D#{d}" })

    # The values of `exprs` (name => C expression) at the end of `text`, and the files read; nil if it doesn't compile
    def read(text, exprs)
      File.write("#{@dir}/ref__.c", text + "\n" + exprs.map { |n, e| "const int REF_#{n} = #{e};\n" }.join)
      out, err, st = Open3.capture3('gcc', '-S', '-o', '-', '-w', '-Werror=implicit-function-declaration', '-Werror=implicit-int',
                                    '-Werror=incompatible-pointer-types', '-Werror=int-conversion', *@flags, '-MD', '-MF', 'ref__.d', 'ref__.c', chdir: @dir)
      @error = err
      return nil unless st.success?
      vals = out.scan(/^REF_(\w+):\n\s+\.(long|zero)\s+(-?\d+)/).to_h { |n, k, v| [n, k == 'zero' ? 0 : v.to_i] }
      [vals, File.read("#{@dir}/ref__.d").scan(/[^\s\\:]+\.[ch]\b/).map { |f| Campaign.clean(f) }.uniq]
    end
    attr_reader :error
  end

  # "src/a/../b/x.h" and "./x.h" as the project names them
  def self.clean(path)
    out = []
    path.split('/').each { |p| next if p == '.' || p.empty?; p == '..' && out.any? && out.last != '..' ? out.pop : out << p }
    (path.start_with?('/') ? '/' : '') + out.join('/')
  end

  class Project
    attr_reader :mods, :tree, :settings, :traits, :checks, :rejected, :decoys, :why

    # With `direct`, each test also calls the inline functions it mocks, straight from the test file.
    # `work` is an empty directory to compile in. Raises Reject when no valid project comes of many draws.
    def initialize(seed, index, work, tries: 80, direct: false)
      @rejected = 0; @direct = direct
      tries.times do |n|
        @r = Random.new(seed * 10_000_019 + index * 131 + n * 7_368_787)
        begin
          draw
          FileUtils.rm_rf(work); FileUtils.mkdir_p(work)
          settle(work)
          return
        rescue Reject => e
          @rejected += 1; (@why ||= []) << e.message
        end
      end
      raise Reject, "seed #{seed} index #{index}"
    end

    # The files with or without the tracing prints
    def files(trace: false) = render(trace)

    def note = @traits.to_a.sort.join(' ')

    private

    def p?(x) = @r.rand < x
    def pick(list) = list.empty? ? nil : list[@r.rand(list.size)]
    def some(list, p) = list.select { p?(p) }
    def mix(list) = list.shuffle(random: @r)
    def weigh(hash)
      n = @r.rand * hash.values.sum
      hash.each { |k, w| return k if (n -= w) < 0 }
      hash.keys.last
    end
    def number = (@used ||= Set.new).then { |u| loop { n = 1000 + @r.rand(90_000); return n if u.add?(n) } }

    # ---- The model -------------------------------------------------------------------------------------------

    def draw
      @used = nil; @traits = Set.new; @checks = []; @decoys = {}
      @roots   = pick([%w[src], %w[src], %w[src lib], %w[app drivers], %w[src vendor]])
      @apart   = weigh(beside: 6, inc: 2, mixed: 2)
      count    = 2 + @r.rand(5)
      names    = mix(NAMES).first(count)
      @mods    = Array.new(count) { |i| module_shell(i, names[i]) }
      pair_up if count > 2 && p?(0.3)
      @gathers = @mods.select(&:gather)
      @defines = p?(0.35) ? [pick(%w[APP_OPT APP_OPT=2])] : []
      link_headers
      fill_modules
      assign_roles
      choose_calls
      choose_settings
      choose_test
    end

    def module_dirs
      root = pick(@roots); sub = Array.new(weigh(0 => 4, 1 => 5, 2 => 2)) { pick(SUBS) }.uniq
      dir  = [root, *sub].join('/')
      apart = @apart == :inc || (@apart == :mixed && p?(0.5))
      return [dir, dir] unless apart
      @traits << 'apart'
      [pick([['inc', *sub], ['include', *sub], [root, *sub, 'inc'], [root, 'api']]).join('/'), dir]
    end

    def module_shell(idx, name)
      dir_h, dir_c = module_dirs
      kind = idx.zero? ? :pair : weigh(pair: 74, no_header: 7, no_source: 13, gather: 9)
      dir_h = nil if kind == :no_header
      dir_c = nil if %i[no_source gather].include?(kind)
      @traits << kind.to_s unless kind == :pair
      guard = weigh(plain: 58, pragma: 8, defined: 13, none: 5, comment: 11, both: 5)
      guard = :plain if dir_h.nil?
      @traits << "guard_#{guard}" if dir_h
      Mod.new(idx: idx, name: name, prefix: name, dir_h: dir_h, dir_c: dir_c, guard: guard, gather: kind == :gather, comment: 1 + @r.rand(3),
              guard_name: pick(["#{name.upcase}_H", "#{name.upcase}_H", "_#{name.upcase}_H_", "#{name.upcase}_INCLUDED", "INC_#{name.upcase}_H"]),
              fns: [], vars: [], inc_h: { top: [], mid: [], bottom: [] }, inc_c: { before: [], after: [] }, hand: [],
              own_place: weigh(first: 6, last: 3, none: dir_h ? 0.4 : 0), macros_first: p?(0.5), preset: nil, fwd: p?(0.15))
    end

    # Two modules of one name in two directories
    def pair_up
      a, b = mix(@mods.reject(&:gather)).first(2)
      return if a.nil? || b.nil? || (a.dir_h && a.dir_h == b.dir_h) || (a.dir_c && a.dir_c == b.dir_c)
      @traits << 'same_named'
      b.name = a.name
      if p?(0.35)
        b.same = a.same = true; b.prefix = a.prefix; @traits << 'same_functions'
      else
        b.prefix = "#{a.name}#{b.idx}"
      end
      b.guard_name = a.guard_name if p?(0.6)
      @traits << 'same_guard' if b.guard_name == a.guard_name
    end

    def link_headers
      hs = @mods.select(&:h)
      order = mix(hs)
      order.each_with_index do |m, i|
        later = order[(i + 1)..]
        later = later.reject { |o| o.name == m.name }
        list = m.gather ? mix(later + order.first(i)).first(1 + @r.rand(3)) : some(later, 0.42)
        list.each { |o| m.inc_h[weigh(top: 8, mid: 1, bottom: 1)] << o }
        m.inc_h[:top] = mix(m.inc_h[:top])
      end
      if order.size > 1 && p?(0.45)
        back = pick(order[1..]); front = pick(order.first(order.index(back)))
        unless back.name == front.name || includes(back).include?(front)
          @traits << 'cycle' if reach(front).include?(back)
          back.inc_h[weigh(top: 4, mid: 3, bottom: 3)] << front
        end
      end
      if hs.size > 2 && p?(0.05)
        a, b = mix(hs.select(&:guarded?)).first(2)
        (b.guard_name = a.guard_name; @traits << 'shared_guard') if a && b
      end
    end

    def includes(m) = m.inc_h.values.flatten
    def reach(m, seen = Set.new)
      includes(m).each { |o| reach(o, seen) if seen.add?(o) }
      seen
    end

    def fill_modules
      @mods.each do |m|
        next if m.gather
        m.id      = m.h && p?(0.6)
        m.setting = m.h && p?(0.45) ? 1 + @r.rand(3) : nil
        m.type    = m.h && p?(0.68) ? weigh(struct: 5, struct_tag: 2, struct_both: 2, enum: 3, enum_tag: 1, union: 1, alias: 2, opaque: 1, nested: 2) : nil
      end
      @mods.each do |m|
        next if m.gather
        others = @mods.reject { |o| o.equal?(m) || o.h.nil? || o.gather }
        if m.h && p?(0.4)
          o = pick(others)
          name = weigh(setting: 5, guard: 2, option: 3, own: 1)
          name = { setting: o && "#{o.up}_SETTING", guard: o && o.guarded? && o.guard_name, option: 'APP_OPT', own: "#{m.up}_TUNE" }[name] || 'APP_OPT'
          m.ask = [name, pick(%w[ifdef ifndef defined not_defined value both])]
          @traits << 'asks'
        end
        near = includes(m).select(&:sized?)
        m.type = near.any? ? :nested : :struct if m.type == :nested
        @traits << "type_#{m.type}" if m.type
        add_functions(m, near)
      end
    end

    def fn(m, name, kind, shape, **more)
      f = Fn.new(mod: m, name: "#{m.prefix}_#{name}", kind: kind, shape: shape, tag: number, reads: [], calls: [], conf: false, mockval: number, **more)
      m.fns << f
      f
    end

    def var(m, name, kind, form: nil, fn: nil)
      v = Var.new(mod: m, name: "#{m.prefix}_#{name}", kind: kind, init: kind == :hw ? 0 : number, form: form, fn: fn, given: nil,
                  qual: %i[state shared].include?(kind) && form.nil? && p?(0.15) ? 'volatile ' : '')
      v.name = name if fn
      m.vars << v
      v
    end

    def add_functions(m, near)
      decos = { 'static inline' => 14, 'static' => 3, 'inline static' => 2, 'static __inline__' => 1 }
      if m.h && (m.c.nil? || p?(0.42))
        @traits << 'inline'
        tick = p?(0.22) && var(m, 'tick', :tick, form: p?(0.3) ? :table : nil)
        (@traits << 'header_static') if tick
        f = fn(m, 'scale', :inline, :int, deco: weigh(decos)); f.conf = p?(0.6); f.reads << tick if tick
        if p?(0.35)
          f = fn(m, 'count', :inline, :void, deco: weigh(decos)); f.reads << var(m, 'n', :local, fn: f); @traits << 'inline_local_static'
        end
      end
      return if m.c.nil?

      state = p?(0.6) && var(m, 'state', :state, form: p?(0.25) ? :box : nil)
      shared = m.h && p?(0.3) && var(m, 'shared', :shared); @traits << 'extern_var' if shared
      hw = p?(0.12) && var(m, 'hw', :hw); @traits << 'extern_undefined' if hw
      base = fn(m, 'base', :pub, :void); base.conf = p?(0.6)
      if p?(0.55)
        f = fn(m, 'hidden', :hidden, :int, deco: 'static'); f.reads << state if state && p?(0.5)
      end
      if p?(0.3)
        f = fn(m, 'tally', pick(%i[pub hidden]), :void, deco: 'static'); f.reads << var(m, 'n', :local, fn: f); @traits << 'local_static'
      end
      f = fn(m, 'apply', :pub, pick(%i[ptr ptr val ret])) if m.type && p?(0.7)
      f.shape = :ptr if f && f.shape != :void && m.type == :opaque && f.name.end_with?('apply')
      d = pick(near)
      if d && p?(0.55)
        fn(m, 'feed', :pub, :ptr, feed: d); @traits << 'typed_prototype'
      end
      get = fn(m, 'get', :pub, pick(%i[void int])); get.conf = p?(0.7)
      get.reads.concat([state, shared, hw, m.vars.find { |v| v.kind == :tick }].select { |v| v && p?(0.75) })
      m.asm = number if p?(0.06)
      @traits << 'asm_beside' if m.asm
    end

    def assign_roles
      @mods.each do |m|
        m.role = m.gather ? :none : weigh(test: 34, mockp: 34, mock: 9, real: 10, both: 4, none: m.idx.zero? ? 0 : 8)
        m.role = :test if m.h.nil? && %i[mock mockp both].include?(m.role)
        m.role = :none if m.c.nil? && m.role == :real
        m.role = :mockp if m.c.nil? && m.role == :mock && p?(0.5)
      end
      # Copies of the same functions can't meet in one test
      twins = @mods.select(&:same)
      twins.last.role = :none if twins.size == 2
      @mods.find { |m| m.idx.zero? }.role = :test if @mods.none?(&:tested?)
      @mods.each { |m| choose_functions(m) }
      raise Reject if @mods.none?(&:tested?)
    end

    # The directive's kind and its CONFIG list, and what they select
    def choose_functions(m)
      m.sel = []; m.mocked = []; m.test_cfg = []; m.mock_cfg = []
      case m.role
      when :test  then m.test_type, m.test_cfg, m.sel    = selection(m)
      when :mockp then m.mock_type, m.mock_cfg, m.mocked = selection(m, mock: true)
      when :mock
        m.mocked = m.fns.reject { |f| %i[hidden inline].include?(f.kind) }
      when :both
        pubs, privs = m.fns.partition { |f| f.kind == :pub }
        if privs.empty?
          one = pick(m.fns)
          m.test_type, m.test_cfg, m.sel = :MODULE, [one.name], [one]
          m.mock_type, m.mocked = :ALL, m.fns - [one]
        else
          case @r.rand(4)
          when 0 then m.test_type, m.sel, m.mock_type, m.mocked = :PUBLIC, pubs, :PRIVATE, privs
          when 1 then m.test_type, m.sel, m.mock_type, m.mocked = :PRIVATE, privs, :PUBLIC, pubs
          when 2
            chosen = some(m.fns, 0.5); chosen = [pick(m.fns)] if chosen.empty? || chosen.size == m.fns.size
            m.test_type, m.test_cfg, m.sel = :MODULE, chosen.map(&:name), chosen
            m.mock_type, m.mocked = :ALL, m.fns - chosen
          else
            m.mock_type, m.mock_cfg, m.mocked = :MODULE, privs.map(&:name), privs
            m.test_type, m.test_cfg, m.sel = :ALL, privs.map { |f| "-#{f.name}" }, pubs
          end
        end
        raise Reject if m.sel.empty? || m.mocked.empty?
      end
    end

    def selection(m, mock: false)
      pubs, privs = m.fns.partition { |f| f.kind == :pub }
      kinds = { ALL: 4, PUBLIC: pubs.any? ? 4 : 0, PRIVATE: privs.any? ? 3 : 0, MODULE: 2 }
      kind  = weigh(kinds)
      base  = { ALL: m.fns, PUBLIC: pubs, PRIVATE: privs, MODULE: [] }[kind].dup
      cfg   = []
      plus  = kind == :PUBLIC ? privs : pubs
      # Mocking public functions alone reads no source, so it can't name a function only the source holds
      plus  = plus.reject { |f| f.kind == :hidden || f.deco == 'static' && f.kind != :inline } if mock && kind == :PUBLIC
      case kind
      when :ALL    then (f = pick(base); base -= [f]; cfg << "-#{f.name}") if base.size > 1 && p?(0.25)
      when :MODULE then (base = some(m.fns, 0.6); base = [pick(m.fns)] if base.empty?; cfg = base.map { |f| (p?(0.3) ? '+' : '') + f.name })
      else
        some(plus, 0.3).each { |f| base << f; cfg << f.name }
        (f = pick(base); base -= [f]; cfg << "-#{f.name}") if base.size > 1 && cfg.empty? && p?(0.15)
      end
      @traits << "config" if cfg.any?
      [kind, cfg, base]
    end

    # Calls go from a lower module to a higher one, and inside a module from public to private, so none recurs
    def choose_calls
      @mods.each do |m|
        own = m.fns
        own.each do |f|
          next if f.deco == 'static' && f.kind == :inline
          later = @mods.select { |o| o.idx > m.idx && o.fns.any? && o.name != m.name }
          case f.kind
          when :inline
            f.calls << own.find { |g| g.name.end_with?('_base') } if p?(0.3) && own.any? { |g| g.name.end_with?('_base') }
            includes(m).select { |o| o.idx > m.idx }.each { |o| g = o.fns.find { |x| x.kind == :inline }; f.calls << g if g && p?(0.4) }
          when :hidden
            f.calls << own.find { |g| g.kind == :inline } if p?(0.3)
          else
            next unless f.name.end_with?('_get')
            f.calls.concat(own.select { |g| g != f && %i[void int].include?(g.shape) && p?(0.5) })
            later.each { |o| f.calls.concat(o.fns.select { |g| g.kind != :hidden && %i[void int].include?(g.shape) && p?(0.38) }) }
            # Another module's variable, through its header
            later.each { |o| v = o.vars.find { |x| x.kind == :shared }; (f.reads << v; @traits << 'reads_other') if v && p?(0.35) }
          end
          f.calls.compact!
          # Of two copies of the same functions, a file sees one, so nothing calls the copy the test leaves out
          f.calls.reject! { |g| g.mod.same && !g.mod.equal?(m) && g.mod.equal?(@mods.select(&:same).last) }
          f.reads.reject! { |v| v.mod.same && !v.mod.equal?(m) && v.mod.equal?(@mods.select(&:same).last) }
          f.calls.uniq!
        end
      end
      settle_calls
      include_what_is_used
    end

    # Drops each call that nothing in this test build could answer
    def settle_calls
      emitted = @mods.flat_map { |m| m.tested? ? m.sel.map { |f| [f, m] } : (m.role == :real ? m.fns.reject { |f| f.kind == :inline && f.deco != 'static' }.map { |f| [f, m] } : []) }
      loop do
        changed = false
        emitted.each do |f, m|
          begin
            run(f, 1, m, {}, nil)
          rescue Unresolved => e
            raise Reject if e.caller_fn.nil?
            e.caller_fn.calls.delete(e.callee); changed = true
          end
        end
        break unless changed
      end
    end

    def include_what_is_used
      @mods.select(&:c).each do |m|
        need = m.fns.reject { |f| f.kind == :inline }.flat_map { |f| f.calls.map(&:mod) + f.reads.map(&:mod) + [f.feed] }.compact.uniq - [m]
        need.select { |o| o.h.nil? }.each { |o| m.hand.concat(m.fns.flat_map(&:calls).select { |g| g.mod.equal?(o) }.uniq) }
        have = m.h && m.own_place != :none ? reach(m) : Set.new
        list = need.select(&:h).reject { |o| have.include?(o) && p?(0.55) }
        list |= mix(@mods.select { |o| o.h && !o.equal?(m) && o.name != m.name }).first(1) if p?(0.25)
        mix(list).each { |o| m.inc_c[p?(0.4) ? :before : :after] << o }
        m.own_place = :first if m.own_place == :none && m.fns.any? { |f| f.kind != :inline && (f.conf && m.conf.any? || f.shape.to_s =~ /ptr|val|ret/ || f.reads.any? { |v| v.mod.equal?(m) && %i[tick shared].include?(v.kind) } || f.calls.any? { |g| g.mod.equal?(m) && g.kind == :inline }) }
        others = @mods.select { |o| o.setting && !o.equal?(m) }
        (o = pick(others); m.preset = "#{o.up}_TUNE"; @traits << 'preset') if others.any? && p?(0.05)
      end
    end

    # ---- What answers a call, and the value it gives -----------------------------------------------------------

    # `tu` is the module whose file the call stands in, or :test
    def resolve(f, tu)
      d = f.mod
      if tu == d
        return :real if d.role == :real || d.role == :none
        return :mock if d.mocked.include?(f)
        return :real if d.sel.include?(f)
        return f.kind == :inline && d.guarded? ? :real : nil
      end
      return nil if f.kind == :hidden && tu != :test
      partial_side = tu == :test || tu.tested?
      if f.kind == :inline
        case d.role
        when :mock  then return @inlines ? :mock : :real
        when :mockp then return partial_side ? (d.mocked.include?(f) ? :mock : (d.guarded? ? :real : nil)) : :real
        when :both  then return partial_side ? (d.mocked.include?(f) ? :mock : (tu == :test && d.sel.include?(f) ? :real : nil)) : :real
        when :test  then return tu == :test ? (d.sel.include?(f) ? :real : nil) : :real
        end
        return :real
      end
      case d.role
      when :test  then d.sel.include?(f) ? :real : nil
      when :both  then d.mocked.include?(f) ? :mock : (tu == :test && d.sel.include?(f) ? :real : nil)
      when :mockp then d.mocked.include?(f) ? :mock : nil
      when :mock  then :mock
      when :real  then :real
      end
    end

    # Runs `f` in the model. `log` collects the bodies that run and the mocks that answer.
    def run(f, arg, tu, env, log, from: nil)
      how = resolve(f, tu) or raise Unresolved.new(from, f)
      if how == :mock
        log[:mocks] << [f, arg] if log
        return f.mockval
      end
      here = f.kind == :inline && tu != f.mod && !(tu == :test && f.mod.tested?) ? tu : f.mod
      log[:ran] << "#{f.kind == :inline ? f.mod.h : f.mod.c}:#{f.name}" if log
      sum = f.tag
      sum += arg if f.shape == :int
      sum += conf_value(here, f.mod) if f.conf && f.mod.conf.any?
      f.reads.each do |v|
        key = %i[tick local].include?(v.kind) && v.fn&.kind != :pub ? [here, v] : v
        sum += env.fetch(key) { v.given || (v.kind == :table ? v.init : v.init) }
      end
      f.calls.each { |g| sum += run(g, g.tag % 7 + 1, here, env, log, from: f) }
      sum
    end

    # Before the plain compile there's no number yet, and no use for one
    def conf_value(tu, m)
      return 0 if @refs.nil?
      @refs.dig(tu, m) or raise Reject, "#{m.name} unseen in #{tu == :test ? tu : tu.name}"
    end

    # ---- Settings ------------------------------------------------------------------------------------------------

    def choose_settings
      hdirs = @mods.filter_map(&:dir_h).uniq
      roots = (@mods.flat_map { |m| [m.dir_h, m.dir_c] }.compact.map { |d| d.split('/').first }).uniq
      mode  = weigh(glob: 6, dirs: 3, dot: 2.2, roots: 1.3, mixed: 1.5)
      @traits << "include_#{mode}"
      list = case mode
             when :glob  then mix(roots).map { |x| "#{x}/**" }
             when :dirs  then mix(hdirs)
             when :dot   then mix([pick(%w[. ./])] + some(hdirs, p?(0.4) ? 0 : 0.7))
             when :roots then mix(roots)
             when :mixed then mix(roots + some(hdirs, 0.5) + (p?(0.3) ? ['.'] : [])).uniq
             end
      if p?(0.15)
        old = "#{pick(roots)}/old"
        @traits << 'excluded'
        @old = old
        list << "-:#{old}"
      else
        @old = nil
      end
      @include = list
      @source  = mix(roots).map { |x| "#{x}/**" } + (@old ? ["-:#{@old}"] : [])
      @prep    = weigh(all: 5, none: 2, mocks: 1.5, tests: 1.5)
      @traits << "prep_#{@prep}"
      @inlines = p?(0.15); @traits << 'treat_inlines' if @inlines
      # What a mock answers depends on it, so the calls are looked at again
      settle_calls
    end

    # The directories searched, as Ceedling passes them to the compiler
    def search_dirs
      dirs = Set.new
      @tree.each_key { |f| d = File.dirname(f); until d == '.'; dirs << d; d = File.dirname(d); end }
      out = []
      @include.each do |e|
        if e.start_with?('-:') then out.reject! { |d| d == e[2..] }
        elsif e.end_with?('/**') then out.concat(dirs.select { |d| d == e[0..-4] || d.start_with?(e[0..-3]) }.sort_by { |d| d.split('/') })
        else out << (%w[. ./].include?(e) ? '.' : e)
        end
      end
      (@support ? ['test/support'] : []) + out.uniq
    end

    # An #include text that reaches header `path` from a file in `from`
    def spell(path, from)
      real = ->(s) { Campaign.clean(s) }
      found = ->(t) { ([from] + @search).map { |s| real.("#{s}/#{t}") }.find { |x| @paths.include?(x) } }
      texts = (@search + (from == File.dirname(path) ? [from] : [])).map { |s| s == '.' ? path : (path.start_with?("#{s}/") ? path.delete_prefix("#{s}/") : nil) }
      texts = texts.compact.uniq.select { |t| found.(t) == path }
      if texts.empty? || p?(0.05)
        up = from.split('/'); down = path.split('/')
        (up.shift; down.shift) while up.any? && down.size > 1 && up.first == down.first
        @traits << 'climbing'
        return ('../' * up.size) + down.join('/')
      end
      p?(0.7) ? texts.min_by(&:size) : pick(texts)
    end

    # ---- The test ------------------------------------------------------------------------------------------------

    def choose_test
      # Assembly, support files and CMock's own includes
      @use_asm = @mods.any?(&:asm) && p?(0.7)
      @support = p?(0.2); @traits << 'support' if @support
      undefined = @mods.flat_map(&:vars).select { |v| %i[shared hw].include?(v.kind) }.select do |v|
        read = @mods.any? { |m| (m.tested? && m.sel.any? { |f| f.reads.include?(v) }) || (m.role == :real && m.fns.any? { |f| f.reads.include?(v) }) }
        home = v.kind == :shared ? (v.mod.tested? || v.mod.role == :real) : v.mod.tested?
        read && (!home || (v.kind == :hw && p?(0.3)))
      end
      @given = undefined.each { |v| v.given = number }
      (@mods.flat_map(&:vars) - @given).each { |v| v.given = nil }
      @mods.each { |m| m.at = m.role && (m.tested? || m.role == :mockp) && p?(0.35) }
      @real_includes = @mods.select(&:h).select { |m| m.role == :real ? p?(0.6) : (m.role == :none ? p?(0.35) : (m.role != :mock && p?(0.1))) }
      @traits << 'real_header_of_partial' if @real_includes.any? { |m| %i[test mockp both].include?(m.role) }
      @cmock_includes = p?(0.12) ? [pick(@mods.select { |m| m.h && m.role != :mock })].compact : []
      @cmock_common = @cmock_includes.empty? && p?(0.06)
      @traits << 'cmock_includes' if @cmock_includes.any? || @cmock_common
      @configs_last = p?(0.4)
      @mods.each { |m| @traits << "role_#{m.role}" }
    end

    # ---- Rendering -------------------------------------------------------------------------------------------------

    def trace(on, text) = on ? "__builtin_printf(\"#{text}\\n\"); " : ''

    def signature(f, proto = false)
      t = f.feed ? f.feed.tref : f.mod.tref
      case f.shape
      when :void then "int #{f.name}(void)"
      when :int  then "int #{f.name}(int x)"
      when :ptr  then "int #{f.name}(#{t} *p)"
      when :val  then "int #{f.name}(#{t} p)"
      when :ret  then "#{t} #{f.name}(int x)"
      end
    end

    def body(f, on)
      m = f.mod; t = f.feed || m
      pre = trace(on, "RAN #{f.kind == :inline ? m.h : m.c}:#{f.name}")
      local = f.reads.select { |v| v.fn }.map { |v| "static int #{v.name} = #{v.init}; " }.join
      f.reads.each { |v| pre += "__builtin_printf(\"ADR #{v.fn ? "#{f.name}.#{v.name}" : v.name} %p\\n\", (void *)&#{v.name}); " if on }
      return "{ #{local}#{pre}#{t.tref} r = (#{t.tref})#{enumish?(t) ? '(x + 1)' : '{ 0 }'}; #{enumish?(t) ? '' : 'r.v = x + 1; '}return r; }" if f.shape == :ret
      terms = [f.tag]
      terms << 'x' if f.shape == :int
      terms << (t.type == :opaque ? '(p != 0)' : (enumish?(t) ? "(int)#{f.shape == :ptr ? '*' : ''}p" : (f.shape == :ptr ? 'p->v' : 'p.v'))) if %i[ptr val].include?(f.shape)
      terms.concat(m.conf) if f.conf
      terms.concat(f.reads.map(&:read))
      terms.concat(f.calls.map { |g| "#{g.name}(#{g.shape == :int ? g.tag % 7 + 1 : ''})" })
      "{ #{local}#{pre}return #{terms.join(' + ')}; }"
    end

    def enumish?(m) = %i[enum enum_tag alias].include?(m.type)

    def define(f, on) = "#{f.kind == :pub ? '' : "#{f.deco} "}#{signature(f)} #{body(f, on)}"

    def type_line(m)
      pad = m.ask ? " char pad[#{m.up}_WIDTH];" : ''
      case m.type
      when :struct      then "typedef struct { int v;#{pad} } #{m.prefix}_t;"
      when :struct_tag  then "struct #{m.prefix}_s { int v;#{pad} };"
      when :struct_both then "typedef struct #{m.prefix}_s { int v;#{pad} } #{m.prefix}_t;"
      when :union       then "typedef union { int v; char c[8]; } #{m.prefix}_t;"
      when :enum        then "typedef enum { #{m.up}_OFF, #{m.up}_ON = 3 } #{m.prefix}_t;"
      when :enum_tag    then "enum #{m.prefix}_e { #{m.up}_OFF, #{m.up}_ON = 3 };"
      when :alias       then "typedef int #{m.prefix}_t;"
      when :opaque      then "typedef struct #{m.prefix}_s #{m.prefix}_t;"
      when :nested      then "typedef struct { int v; #{pick_near(m).tref} inner; } #{m.prefix}_t;"
      end
    end

    def pick_near(m) = includes(m).find(&:sized?)

    def ask_lines(m)
      name, form = m.ask
      open = { 'ifdef' => "#ifdef #{name}", 'ifndef' => "#ifndef #{name}", 'defined' => "#if defined(#{name})", 'not_defined' => "#if !defined(#{name})",
               'value' => "#if #{name}+0 > 1", 'both' => "#if defined(#{name}) && (#{name}+0 != 1)" }[form]
      [open, "#define #{m.up}_WIDTH 5", '#else', "#define #{m.up}_WIDTH 11", '#endif']
    end

    def header_text(m, on)
      inc = ->(place) { m.inc_h[place].uniq.map { |o| "#include \"#{@spelled[[m.h, o]] ||= spell(o.h, m.dir_h)}\"" } }
      return (guard_open(m) + inc.(:top) + inc.(:mid) + inc.(:bottom) + guard_close(m)).join("\n") + "\n" if m.gather

      macros = [m.id && "#define #{m.up}_ID #{m.idx * 100 + 17}", m.setting && "#define #{m.up}_SETTING #{m.setting}"].select { |x| x }
      asked  = m.ask ? ask_lines(m) : []
      lines  = m.macros_first ? macros + inc.(:top) + asked : inc.(:top) + macros + asked
      lines << type_line(m) if m.type
      lines += inc.(:mid)
      m.vars.each do |v|
        lines << "static #{v.form == :table ? "const int #{v.name}[2] = { 1, #{v.init} };" : "int #{v.name} = #{v.init};"}" if v.kind == :tick
        lines << "extern #{v.qual}int #{v.name};" if v.kind == :shared || v.kind == :hw
      end
      protos = m.fns.select { |f| f.kind == :pub }
      lines += protos.map { |f| "#{signature(f)};" }
      lines += m.fns.select { |f| f.kind == :inline }.map { |f| define(f, on) }
      lines += inc.(:bottom)
      (guard_open(m) + lines + guard_close(m)).join("\n") + "\n"
    end

    def guard_open(m)
      g = m.guard_name
      { plain: ["#ifndef #{g}", "#define #{g}"], pragma: ['#pragma once'], defined: [m.comment == 1 ? "#if !defined #{g}" : "#if !defined(#{g})", "#define #{g}"], none: [],
        comment: [['/* The module header */', "/*\n * Copyright\n * #ifndef NOT_A_GUARD\n */", "// Generated\n"][m.comment - 1], "#ifndef #{g}", "#define #{g}"],
        both: ['#pragma once', "#ifndef #{g}", "#define #{g}"] }[m.guard]
    end

    def guard_close(m) = m.guarded? ? [["#endif", "#endif /* #{m.guard_name} */", "#endif // #{m.guard_name}"][m.comment - 1]] : []

    def source_text(m, on)
      inc = ->(list) { list.uniq.map { |o| "#include \"#{@spelled[[m.c, o]] ||= spell(o.h, m.dir_c)}\"" } }
      own = m.h && m.own_place != :none ? ["#include \"#{@spelled[[m.c, m]] ||= spell(m.h, m.dir_c)}\""] : []
      lines = m.preset ? ["#define #{m.preset} 1"] : []
      lines += m.own_place == :last ? inc.(m.inc_c[:before] + m.inc_c[:after]) + own : inc.(m.inc_c[:before]) + own + inc.(m.inc_c[:after])
      lines += m.hand.map { |g| "#{signature(g)};" }
      lines << "struct #{m.prefix}_s { int v; };" if m.type == :opaque
      lines << "int #{m.prefix}_fast(void);" if m.asm && @use_asm
      m.vars.each do |v|
        lines << (v.form == :box ? "static struct { int n; } #{v.name} = { #{v.init} };" : "static #{v.qual}int #{v.name} = #{v.init};") if v.kind == :state
        lines << "#{v.qual}int #{v.name} = #{v.init};" if v.kind == :shared
        lines << "extern int #{v.name};" if v.kind == :hw && m.h.nil?
      end
      fns = m.fns.reject { |f| f.kind == :inline }
      lines += fns.select { |f| f.kind == :hidden }.map { |f| "static #{signature(f)};" } if m.fwd
      lines += fns.sort_by { |f| [f.kind == :hidden ? 0 : 1, f.name.end_with?('_get') ? 1 : 0] }.map { |f| define(f, on) }
      lines.join("\n") + "\n"
    end

    def test_text(on, plain: false)
      lines = plain ? [] : ['#include "unity.h"', '#include "ceedling.h"']
      items = []
      @mods.each do |m|
        if m.tested?
          items << [plain ? (m.h ? "#include \"#{m.h}\"" : nil) : "#include #{directive('TEST', m.test_type, m)}", config('TEST', m, m.test_cfg)]
        end
        if %i[mockp both].include?(m.role)
          items << [plain ? "#include \"#{m.h}\"" : "#include #{directive('MOCK', m.mock_type, m)}", config('MOCK', m, m.mock_cfg)]
        end
        items << [plain ? "#include \"#{m.h}\"" : "#include \"mock_#{m.name}.h\"", nil] if m.role == :mock
      end
      items.concat(@real_includes.map { |m| ["#include \"#{@spelled[[:test, m]] ||= spell(m.h, 'test')}\"", nil] })
      items << ['#include "helper.h"', nil] if @support
      items = items.shuffle(random: Random.new(@order ||= @r.rand(1 << 30)))
      items.each { |a, b| lines << a if a; lines << b if b && !@configs_last && !plain }
      lines.concat(items.filter_map(&:last)) if @configs_last && !plain
      return lines.join("\n") + "\n" if plain

      @mods.each do |m|
        lines << "TEST_SOURCE_FILE(\"#{m.c}\")" if m.role == :real && !@real_includes.include?(m) || (m.role == :real && @mods.count { |o| o.name == m.name } > 1)
        lines << "TEST_SOURCE_FILE(\"#{m.c.sub(/c\z/, 'S')}\")" if m.asm && @use_asm && m.tested? && m.comment > 1
      end
      @given.each { |v| lines << "#{v.qual}int #{v.name} = #{v.given};" unless @support && v.mod.idx.odd? }
      lines << 'void setUp(void) {}' << 'void tearDown(void) {}'
      lines.concat(cases(on))
      lines.join("\n") + "\n"
    end

    def directive(side, kind, m)
      word = kind == :MODULE ? '' : "#{kind}_"
      return "#{side}_PARTIAL_#{word}MODULE(#{m.name})" unless @at[m]
      "#{side}_PARTIAL_#{word}MODULE_AT(#{@at[m]}, #{m.name})"
    end

    def config(side, m, list)
      return nil if list.nil? || list.empty?
      @at[m] ? "#{side}_PARTIAL_CONFIG_AT(#{@at[m]}, #{m.name}, #{list.join(', ')})" : "#{side}_PARTIAL_CONFIG(#{m.name}, #{list.join(', ')})"
    end

    # One test for each selected function, and one more for each variable of its own it reads
    def cases(on)
      @checks = []
      out = []
      @mods.select(&:tested?).each do |m|
        m.sel.each do |f|
          out << a_case(on, f, "test_#{f.name}#{m.idx}", {}, nil)
          f.reads.each { |v| out << poke(on, f, v) }
        end
        out << view(on, m)
      end
      @mods.select { |m| m.role == :mockp }.each { |m| out << view(on, m) }
      out.concat(direct_calls(on)) if @direct
      out.compact
    end

    def direct_calls(on)
      @mods.select { |m| %i[mockp both].include?(m.role) }.flat_map { |m| m.mocked.select { |f| f.kind == :inline } }.map do |f|
        name = "test_mocked_#{f.name}#{f.mod.idx}"; arg = f.shape == :int ? '4' : ''
        @checks << { name: name, ran: [], mocks: [f.name] }
        "void #{name}(void) { #{trace(on, "BEG #{name}")}#{f.name}_ExpectAndReturn(#{[arg, f.mockval].reject { |x| x == '' }.join(', ')}); TEST_ASSERT_EQUAL(#{f.mockval}, #{f.name}(#{arg})); }"
      end
    end

    def call_text(f)
      t = f.feed || f.mod
      case f.shape
      when :void then ['', "#{f.name}()", 0]
      when :int  then ['', "#{f.name}(4)", 0]
      when :ret  then ['', enumish?(t) ? "(int)#{f.name}(4)" : "#{f.name}(4).v", nil]
      else
        return ['', "#{f.name}(0)", 0] if t.type == :opaque
        ["static #{t.tref} obj; #{enumish?(t) ? "obj = (#{t.tref})3" : 'obj.v = 3'}; ", "#{f.name}(#{f.shape == :ptr ? '&' : ''}obj)", 3]
      end
    end

    def a_case(on, f, name, env, poked)
      log = { ran: [], mocks: [] }
      set, call, add = call_text(f)
      value = run(f, 4, f.mod, env, log)
      value = add.nil? ? 5 : value + add
      mocks = log[:mocks].map { |g, a| "#{g.name}_ExpectAndReturn(#{g.shape == :int ? "#{a}, " : ''}#{g.mockval}); " }.join
      @checks << { name: name, ran: log[:ran], mocks: log[:mocks].map { |g, _| g.name }, poked: poked && (poked.fn ? "#{poked.fn.name}.#{poked.name}" : poked.name), many: poked&.kind == :tick }
      before = after = ''
      if poked
        lhs = poked.fn ? "PARTIAL_LOCAL_VAR(#{poked.fn.name}, #{poked.name})" : poked.read
        before = "#{lhs} = #{env.values.first}; "
        before += "__builtin_printf(\"TST #{@checks.last[:poked]} %p\\n\", (void *)&#{poked.fn ? lhs : poked.name}); " if on
        after  = " #{lhs} = #{poked.given || poked.init};"
      end
      "void #{name}(void) { #{set}#{trace(on, "BEG #{name}")}#{before}#{mocks}TEST_ASSERT_EQUAL(#{value}, #{call});#{after} }"
    end

    def poke(on, f, v)
      return nil if v.form == :table
      return nil if !v.mod.equal?(f.mod) && !(v.mod.tested? || (v.given && !(@support && v.mod.idx.odd?)))
      env = { (%i[tick local].include?(v.kind) && v.fn&.kind != :pub ? [f.mod, v] : v) => 500 + f.mod.idx }
      a_case(on, f, "test_#{f.name}_sees_#{v.name}#{f.mod.idx}", env, v)
    end

    # The test must read the module's macros and types as the module does, where the plain headers would show them so
    def view(on, m)
      seen = @refs && @refs.dig(:test, m)
      return nil if m.conf.empty? || seen.nil? || @refs.dig(m, m) != seen
      "void test_view_#{m.prefix}#{m.idx}(void) { TEST_ASSERT_EQUAL(#{seen}, #{m.conf.join(' + ')}); }".tap { @checks << { name: "test_view_#{m.prefix}#{m.idx}", ran: nil } }
    end

    def render(on)
      out = {}
      @mods.each { |m| out[m.h] = header_text(m, on) if m.h; out[m.c] = source_text(m, on) if m.c }
      @mods.select(&:asm).each do |m|
        out[m.c.sub(/c\z/, 'S')] = ".globl #{m.prefix}_fast\n#{m.prefix}_fast:\n  movl $#{m.asm}, %eax\n  ret\n.section .note.GNU-stack,\"\",@progbits\n" if m.c
      end
      if @old
        m = @mods.find { |x| x.idx == @old.sum % @mods.size && x.h } || @mods.first
        @decoys = {}
        @decoys["#{@old}/#{m.name}.h"] = "#ifndef #{m.guard_name}\n#define #{m.guard_name}\n#error \"An excluded header\"\n#endif\n"
        @decoys["#{@old}/#{m.name}.c"] = "#error \"An excluded source\"\n"
        out.merge!(@decoys)
      end
      if @support
        out['test/support/helper.h'] = "#ifndef HELPER_H\n#define HELPER_H\nint helper_id(void);\n#endif\n"
        out['test/support/helper.c'] = "#include \"helper.h\"\n" + @given.select { |v| v.mod.idx.odd? }.map { |v| "#{v.qual}int #{v.name} = #{v.given};\n" }.join + "int helper_id(void) { return 1; }\n"
      end
      out[@common] = "#ifndef COMMON_H\n#define COMMON_H\n#include <stdint.h>\n#endif\n" if @common
      out[@test] = test_text(on) if @at
      out
    end

    # Fixes the spellings and the numbers only a compiler knows, then the tests
    def settle(work)
      @spelled = {}; @refs = nil; @order = nil; @at = nil
      @test  = "test/test_#{@mods.first.name}_all.c"
      home   = @include.map { |e| e.sub(%r{/?\*\*\z}, '').sub(%r{\A\./?\z}, '') }.reject { |e| e.start_with?('-:') }.first
      @common = @cmock_common ? [home, 'common.h'].reject { |x| x.to_s.empty? }.join('/') : nil
      raise Reject if @mods.filter_map(&:h).uniq.size != @mods.count(&:h) || @mods.filter_map(&:c).uniq.size != @mods.count(&:c)
      @search = []; @paths = Set.new
      @tree   = @mods.flat_map { |m| [m.h, m.c] }.compact.to_h { |f| [f, ''] }
      @tree.merge!("#{@old}/x.h" => '') if @old
      @paths  = @tree.keys.to_set
      @search = search_dirs
      reachable = ->(m) { @search.include?(m.dir_h) }
      @mods.each { |m| raise Reject if m.role == :mock && (!reachable.(m) || first_found("#{m.name}.h") != m.h) }
      @tree = render(false)
      @paths = @tree.keys.to_set | (@old ? ["#{@old}/x.h"] : [])
      name_directories
      @tree.each { |f, t| next if @decoys.key?(f) || f == @test; FileUtils.mkdir_p(File.dirname("#{work}/#{f}")); File.write("#{work}/#{f}", t) }
      FileUtils.mkdir_p("#{work}/test")
      measure(Plain.new(work, @search, @defines))
      @tree = render(false)
      @settings = project_settings
      raise Reject if @checks.empty?
    end

    def first_found(text) = @search.map { |s| Campaign.clean("#{s}/#{text}") }.find { |x| @paths.include?(x) }

    # The directory each `_AT` directive names. A module a bare name wouldn't reach must have one.
    def name_directories
      @at = {}
      @mods.select { |m| m.tested? || m.role == :mockp }.each do |m|
        twins = @mods.select { |o| o.name == m.name && !o.equal?(m) }
        far   = m.h && first_found("#{m.name}.h") != m.h
        next unless m.at || twins.any? || (far && p?(0.95))
        # A directory that ends only one of a module's two paths finds half the module, on either checkout
        halves = m.dir_h && m.dir_c && (m.dir_h.split('/') & m.dir_c.split('/')).empty?
        next if halves && twins.empty? && !p?(0.1)
        raise Reject if halves && twins.any? && !p?(0.2)
        dirs  = [m.dir_h, m.dir_c].compact.uniq
        names = dirs.map { |d| parts = d.split('/'); (1..parts.size).map { |k| parts.last(k).join('/') } }
        common = names.reduce(:&)
        list  = common.any? ? common : names.first(1).flatten
        list  = names.flatten.uniq if p?(0.04)
        list  = list.reject { |x| twins.any? { |o| [o.dir_h, o.dir_c].compact.any? { |d| d == x || d.end_with?("/#{x}") } } }
        joined = m.h ? list.select { |x| first_found("#{x}/#{m.name}.h") == m.h } : []
        list = joined if joined.any? && p?(far ? 0.95 : 0.6)
        raise Reject if list.empty?
        @at[m] = pick(list)
        @traits << 'at'
      end
    end

    # Compiles each module plainly and reads the numbers a test asserts
    def measure(plain)
      @refs = {}
      @mods.reject(&:gather).each do |m|
        wanted = [m, *conf_mods(m)].uniq.reject { |d| d.conf.empty? }
        # A source that never includes its own header is read as including it last, as the Partial does
        text = "#include \"#{m.c || m.h}\"" + (m.c && m.h && m.own_place == :none ? "\n#include \"#{m.h}\"" : '')
        vals, read = plain.read(text, wanted.to_h { |d| [d.idx, d.conf.join(' + ')] })
        raise Reject, plain.error if vals.nil?
        # Each header this module names must be the one meant, and not a namesake
        named = (m.c ? m.inc_c.values.flatten + (m.h && m.own_place != :none ? [m] : []) : []) + includes(m)
        raise Reject unless m.own_place == :none || named.all? { |o| read.include?(o.h) }
        raise Reject if read.any? { |f| @decoys.key?(f) }
        @refs[m] = wanted.to_h { |d| [d, vals.fetch(d.idx.to_s)] }
      end
      shown = @mods.select { |m| (m.tested? || m.role == :mockp) && m.h && m.conf.any? && !(m.role == :both) }
      vals, = plain.read(test_text(false, plain: true), shown.to_h { |d| [d.idx, d.conf.join(' + ')] })
      @traits << (vals ? 'test_plain' : 'test_not_plain')
      @refs[:test] = vals ? shown.to_h { |d| [d, vals[d.idx.to_s]] } : {}
    end

    # The modules whose inline functions run inside `m`'s own file
    def conf_mods(m)
      seen = Set.new; todo = m.fns.dup; out = []
      while (f = todo.shift)
        next unless seen.add?(f)
        out << f.mod if f.kind == :inline && f.conf
        todo.concat(f.calls.select { |g| g.kind == :inline })
      end
      out
    end

    def project_settings
      cmock = { mock_prefix: 'mock_', plugins: [:ignore] }
      cmock[:treat_inlines] = :include if @inlines
      extra = @cmock_includes.filter_map { |m| t = @search.map { |s| s == '.' ? m.h : (m.h.start_with?("#{s}/") ? m.h.delete_prefix("#{s}/") : nil) }.compact.select { |x| first_found(x) == m.h }.min_by(&:size) }
      extra << 'common.h' if @common
      cmock[:includes] = extra if extra.any?
      out = { project: { use_test_preprocessor: @prep }, cmock: cmock,
              paths: { test: @support ? ['test/**', '-:test/support'] : ['test/**'], source: @source, include: @include } }
      out[:paths][:support] = ['test/support'] if @support
      out[:defines] = { test: @defines } if @defines.any?
      out.merge!(test_build: { use_assembly: true }, extension: { assembly: '.S' }) if @use_asm
      out
    end
  end
end

if $PROGRAM_NAME == __FILE__
  # ruby generator.rb SEED INDEX: shows one project
  require 'tmpdir'
  Dir.mktmpdir { |d| p = Campaign::Project.new(ARGV[0].to_i, ARGV[1].to_i, d); puts YAML.dump(p.settings), p.note, "rejected #{p.rejected}"; p.files(trace: ARGV[2] == 'trace').each { |f, t| puts "=== #{f}", t } }
end
