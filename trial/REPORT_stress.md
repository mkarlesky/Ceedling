Status: complete

# Stress run: `Partials::TwoForms`, at `origin/base/m4b-done` (13f7f44)

## Verdict

**The merge gave no wrong answer.** No fault showed in `TwoForms.merge`, in the two forms it was given, or in line numbering.

**One weakness is in the macro names, and it can silence a stop.** `FileWrapper.generate_partial_macro` tells two modules of one file name apart by 32 bits of hash alone. `dv3/uart` and `obp/uart` both get `CEEDLING_PARTIAL_WANTED_F6C4F6AC_UART_TYPES`. It is very unlikely by chance. Details below.

Everything else asked for passed: the retained fuzz groups, the richer inputs, Windows' rules and Ruby 3.0.7. Every planted fault was caught by at least one checker.

## Finding: two modules can share a wanted macro

- **Smallest inputs:** modules `dv3/uart` and `obp/uart`. For the name `m`: `23z5/m` and `2uti/m`.
- **How it showed:** 1,000,000 random paths gave 1,999,664 headers and 1,999,650 macros, so 14 pairs share one. All are hash collisions between base names that fold to the same text, mostly names of punctuation and accents. The two pairs above come from a search over short directory names.
- **Code or reference:** the reference ("no two paths alike") is what the task asks. The code's comment says modules sharing a base name get macros of their own, which holds only up to a 32-bit hash. Include guards of the same pair still differ, as they also hold the path's text. The macro holds only the base name.
- **Consequence, shown with `gcc`:** both modules tested, each real header holding a `static` variable. `obp/uart`'s real header comes first. In the second form `dv3/uart`'s header defines the shared macro, so `obp/uart`'s `#ifndef ... #error` is skipped. `gcc` exits 0. With `aaa/uart` in place of `dv3/uart` it stops, as it should. The script is at the end.
- **Limit of that demonstration:** it compiles the second form directly. In a build, the second form is used only after the first has failed, so the same file would also need some other first-form failure.
- **How a project reaches it:** two Partial modules with one file name in different directories, whose generated headers meet in one translation unit. By chance a pair collides once in 4.3 billion. With 300 modules of one file name, the chance that any pair does is about 1 in 100,000. Once it happens it happens in every build.
- **Possible fix, not tried:** more hash digits, or the folded directory in the macro as the include guard has it.

## Seen, and no fault of the branch

- **A byte that is not UTF-8** in a macro invocation of a tested module's header raises `ArgumentError` in `GeneratorPartials#_title` when the generator is called directly. b67fd9d9 raises the same error for that input, from its source writer. No build reaches it: six small projects with Latin-1 and UTF-8 bytes gave the same result on both (pass: a comment, and a UTF-8 literal; fail: a macro invocation, and a string literal in a tested inline function, a mocked inline function and a mocked macro). Each of the failing builds stops with `invalid byte sequence in UTF-8` on both.
- **A `#define` ending in `\` before a blank line** keeps its `\` through `CExtractor` when given raw text, which would splice into the next generated line. A real build extracts from the preprocessed copy, where the macro reads `#define B_EMPTY`, and passes on both.
- **`\` then `\r\n`** splits a macro when `CExtractor` is given raw text. A real build with `\r\n` files and macros over several lines passes on both.

## 1. Retained fuzz groups

Seeds 11, 2222, 333333, 44444444 and 987654321, `TWO_FORMS_FUZZ_RUNS=200000`, one process for each seed and group, 3 at a time on 4 processors.

```
TWO_FORMS_FUZZ_SEED=<seed> TWO_FORMS_FUZZ_RUNS=200000 bundle exec rspec spec/units/partials/two_forms_spec.rb:<line>
```

Each of the 4 groups ran 1,000,000 cases. All 20 jobs printed `1 example, 0 failures`. The longest took 6 minutes 27 seconds. The first group writes three headers a case.

## 2. Richer inputs

`gen.rb`, below. It builds `CModule` items directly, so it can put `\r\n` and non-ASCII bytes in their text. It does not run `CExtractor`.

For every two-form header it checks that the first form equals the header written alone, that the merged file is exactly the two forms in the expected layout, and that every line of the first form keeps its number. The sample is also run through `gcc -E -P -dD -undef` with the macro off and on, each with and without the real header's guard defined, and compared with the form alone. `typedef char lN[__LINE__];` items put line numbers in that output. The first form must never stop, and the second must not stop without the real header where there is a guard.

```
LANG=en_US.UTF-8 bundle exec ruby -I lib /tmp/gen.rb <seed> 20000 1000     # seeds 101 202 303 404 505
```

| Seed | Headers | Two forms | Second form holds `#error` | `gcc` comparisons | of which stop | Failures |
| --- | --- | --- | --- | --- | --- | --- |
| 101 | 53414 | 51098 | 15386 | 10672 | 1034 | none |
| 202 | 53269 | 50998 | 15366 | 10676 | 963 | none |
| 303 | 53392 | 51084 | 15492 | 10700 | 977 | none |
| 404 | 53411 | 51140 | 15626 | 10732 | 969 | none |
| 505 | 53296 | 50917 | 15299 | 10572 | 970 | none |

That is 100,000 cases and a sample of 5,000. A case can have no types, so fewer than three headers. In a smaller run that tallied the reasons, every stop was the intended `#error`, under the second form.

One more run replaced item text with raw bytes holding invalid UTF-8 (seed 606, 5,000 cases, sample 250): 13369 headers, 2680 comparisons, no failures.

## 3. Macro names

```
LANG=en_US.UTF-8 bundle exec ruby -I lib /tmp/macros.rb 20261226 1000000
paths=1000000 headers=1999664 macros=1999650 longest=233 failures={:alike=>14}
```

Paths held spaces, dots, brackets, accents, combining marks, leading digits, double underscores and punctuation. Every name was an ASCII C identifier with no double underscore and no reserved form. `gcc -std=c99 -pedantic -Wall -fsyntax-only` accepted all of them.

## 4. Windows' rules

`rspec -r /tmp/winload.rb <file>`. I confirmed that `ProjectPaths::WINDOWS` is true under it, and that each checkout loads its own `lib`.

| Spec file in `spec/units` | Branch | b67fd9d9 |
| --- | --- | --- |
| `filesystem/file_wrapper_spec.rb` | 72, 0 failures | 69, 0 failures |
| `generators/generator_partials_spec.rb` | 104, 0 failures | 92, 0 failures |
| `partials/include_groups_spec.rb` | 5, 0 failures | 4, 0 failures |
| `partials/partializer_spec.rb` | 255, 0 failures | 212, 0 failures |
| `partials/two_forms_spec.rb` | 13, 0 failures | not there |
| `partials_manager_spec.rb` | 54, 0 failures | 50, 0 failures |
| `test_build_executor_spec.rb` | 199, 0 failures | 180, 0 failures |
| `test_build_planner_spec.rb` | 83, 0 failures | 78, 0 failures |

## 5. Ruby 3.0

`ruby 3.0.7p220`, the prebuilt Ubuntu 24.04 archive of the `ruby/ruby-builder` releases, since `cache.ruby-lang.org` was not reachable. Gems were resolved afresh in a throwaway checkout with Bundler 2.2.33.

The branch adds or changes the eight `spec/units` files above and no file in `spec/integration`. Together: `785 examples, 0 failures`, and the same counts file by file.

## 6. Planted faults

One fault at a time in a separate checkout. "Examples" are the `.merge` and `.attempts` examples, "fuzz" the four retained groups, and "generator" is `gen.rb` with seed 1, 500 cases and a sample of 50.

| Fault in `two_forms.rb` | Examples | Fuzz | Generator |
| --- | --- | --- | --- |
| Blank line kept, so line numbers shift | caught | caught | caught |
| Forms swapped | caught | caught | caught |
| `#ifdef` for `#ifndef` | caught | caught | caught |
| Equal forms merged too | caught | **missed** | caught |
| Forms equal if their lengths are | **missed** | caught | caught |
| Second form dropped if no longer than the first | caught | caught | caught |
| Closing guard dropped | caught | caught | caught |
| Trailing blank line trimmed | caught | caught | caught |
| Attempts reversed | caught | missed | missed |
| Second attempt shares the dependency file | caught | missed | missed |

The last two are outside what the fuzz groups and the generator read.

| Fault in `generate_partial_macro` | `macros.rb`, 20,000 paths | `two_forms` and `file_wrapper` specs |
| --- | --- | --- |
| `squeeze` removed | 38262 double underscores | 2 failures |
| Folding removed | 37508 bad identifiers | 2 failures |
| Hash of the base name alone | 5578 alike | 3 failures |

## Not checked

- `gcc -E` was GCC 13.3 only. No `clang` or `gcc-14` comparison.
- The generator only preprocesses. It does not compile the headers or the generated sources, and gives no `.c` file to `gcc`.
- The generator does not stress `TwoForms.attempts`, the retry in `TestBuildExecutor`, or the include remapping in `Partializer`.
- No real Windows or macOS. No `spec/system`, contract rows, integration specs or the trial projects. `trial/run.rb` was used only for small projects of my own.
- `HeaderCollisionSpecialist` and `origin/cloud/m4b-guidance`.

## Source: `gen.rb`

```ruby
# Throwaway stress generator for Partials::TwoForms through GeneratorPartials.
# Run from the repository root: LANG=en_US.UTF-8 bundle exec ruby -I lib /tmp/gen/gen.rb SEED CASES SAMPLE
require 'stringio'
require 'tmpdir'
require 'fileutils'
require 'open3'
require 'constructor'
require 'ceedling/encodinator'
require 'ceedling/c_extractor/c_extractor_types'
require 'ceedling/filesystem/file_path_utils'
require 'ceedling/filesystem/file_wrapper'
require 'ceedling/generators/generator_partials'
require 'ceedling/includes/includes'
require 'ceedling/partials/include_groups'
require 'ceedling/partials/two_forms'

SEED, CASES, SAMPLE = ARGV.map( &:to_i )
T = CExtractorTypes
MACRO = Partials::TwoForms::MACRO

module Capture
  class << self; attr_accessor :forms; end
  def merge(a, b)
    Capture.forms = [a.dup, b.dup]
    super
  end
end
Partials::TwoForms.singleton_class.prepend( Capture )

class MemFiles
  attr_reader :files
  def initialize; @files = {}; end
  def mkdir(_); end
  def open(path, _mode)
    yield( @files[path] = StringIO.new( ''.b ) )
  end
end
FW = MemFiles.new
GEN = GeneratorPartials.new( file_wrapper: FW, file_path_utils: FilePathUtils.allocate, loginator: nil )
Extras = Struct.new( :items ) do
  def empty?; items.empty?; end
end

R = Random.new( SEED )
def pick(a) = a.sample( random: R )
def chance(p) = R.rand < p

NOISE = ['#else', '#endif', '#ifndef CEEDLING_PARTIALS_SECOND_FORM', '#endif // X', '*/ /*', "caf\u00e9 \u00b5 \u2713", '"', "'", '#error no', 'a \\ b'].freeze
def noise = pick( NOISE ).sub( '*/ /*', '* / /*' )
def block(eol) = chance( 0.5 ) ? "/* #{noise} */" : "/* x#{eol}#{noise}#{eol}*/"
def line_comment(eol) = "// #{noise.tr( '\\', '/' )}#{eol}"
def comment(eol) = chance( 0.6 ) ? '' : (chance( 0.5 ) ? " #{block( eol )}" : " #{line_comment( eol )}")

def item(n, origin, eol)
  s = ->( kind, text, **o ) { T::CStatement.new( kind: kind, text: text, **o ) }
  i =
    case R.rand( 10 )
    when 0
      c = chance( 0.5 ) ? " #{block( eol )}" : ''
      s[:macro, chance( 0.5 ) ? "#define M#{n}(x) \\#{eol}    ((x) + \\#{eol}#{c} #{n})" : "#define M#{n} #{n}#{c}"]
    when 1
      s[:typedef, chance( 0.5 ) ? "typedef enum {#{comment( eol )}#{eol}  E#{n},#{eol}  F#{n}#{eol}} t#{n};" : "typedef char l#{n}[__LINE__];"]
    when 2
      s[:aggregate, "struct s#{n} {#{comment( eol )}#{eol}  int a;#{eol}};"]
    when 3
      s[:aggregate, "struct {#{comment( eol )} int a; };", type_name: "formed#{n}_t"]
    when 4
      T::CVariableDeclaration.new( name: "v#{n}", type: 'int', text: "int v#{n};", decorators: pick( [[], ['static'], ['volatile'], ['static', 'const']] ) )
    when 5
      T::CVariableDeclaration.new( name: "x#{n}", type: 'int', text: "int x#{n}[4];", array_suffix: '[4]', decorators: pick( [[], ['extern']] ) )
    when 6
      T::CVariableDeclaration.new( name: "p#{n}", type: 'int', declarator: "(*p#{n})(int)", text: "int (*p#{n})(int);" )
    when 7
      s[:invocation, "DEFINE_THING(n#{n}#{chance( 0.3 ) ? eol + '  ' : ''})"]
    when 8
      T::CFunctionDeclaration.new( name: "d#{n}", signature: "int d#{n}(void);" )
    else
      body = pick( ['{ return 0; }', "{ static int c;#{eol} return ++c; }", "{#{comment( eol )}#{eol} return 1; }"] )
      T::CFunctionDefinition.new( name: "f#{n}", signature: "int f#{n}(void)", body: body, code_block: "int f#{n}(void) #{body}" )
    end
  i.origin = origin
  i
end

def a_module(eol)
  header = R.rand( 0..5 )
  source = R.rand( 0..4 )
  header = source = 0 if chance( 0.08 )
  seq = Array.new( header ) { |n| item( n, :header, eol ) } + Array.new( source ) { |n| item( 10 + n, :source, eol ) }
  of = ->( k ) { seq.select { |i| i.is_a?( k ) } }
  st = of[T::CStatement].group_by( &:kind )
  T::CModule.new(
    type_definitions: st[:typedef] || [], aggregate_definitions: st[:aggregate] || [], macro_definitions: st[:macro] || [],
    macro_invocations: st[:invocation] || [], variable_declarations: of[T::CVariableDeclaration],
    function_definitions: of[T::CFunctionDefinition], function_declarations: of[T::CFunctionDeclaration], element_sequence: seq
  )
end

INCLUDE_NAMES = (0..9).map { |i| "i#{i}.h" } + ['dir/s 1.h', "\u00e9.h"]
def includes = Array.new( R.rand( 0..6 ) ) { chance( 0.85 ) ? UserInclude.new( pick( INCLUDE_NAMES ) ) : SystemInclude.new( pick( INCLUDE_NAMES ) ) }
def groups(closing) = Partials::IncludeGroups.new( leading: includes, following: includes, closing: closing && chance( 0.4 ) ? includes : [] )

PARTS = ['a', 'B', 'z', '0', '9', '_', '__', '-', '.', ' ', '(', ')', '[', ']', "\u00e9", "\u00dc"].freeze
def module_name
  dirs = Array.new( R.rand( 0..2 ) ) { pick( ['lib', 'src_', 'x y', 'v1.2', "\u00e9t\u00e9", '[a]', '..'] ) }
  (dirs + [pick( ['m', '1', '_', "\u00e9"] ) + Array.new( R.rand( 0..6 ) ) { pick( PARTS ) }.join]).join( '/' )
end

# One header, merged and each form alone
def write(kind, name, c_module, guard, one, two, extras)
  FW.files.clear
  Capture.forms = nil
  common = { name: name, c_module: c_module, output_path: '/out', include_guard: guard }
  funcs = c_module.function_definitions
  run = lambda do |first, second|
    case kind
    when :types     then GEN.generate_types( **common, includes: first.leading, following_includes: first.following, second: second )
    when :interface then GEN.generate_interface( **common, function_declarations: funcs, includes: first.leading, following_includes: first.following, extras: extras, second: second )
    else GEN.generate_implementation( **common, function_definitions: funcs, source_includes: [], header_includes: first.leading, header_following_includes: first.following, second: second )
    end
    FW.files.find { |p, _| p.end_with?( "_#{kind}.h" ) || p.end_with?( "_#{kind == :implementation ? 'impl' : kind}.h" ) }&.last&.string
  end
  merged = run.call( one, two )
  return nil if merged.nil?

  forms = Capture.forms || [merged, merged]
  alone = run.call( one, nil )
  extras_files = FW.files.reject { |p, _| p.end_with?( '.c' ) || p.end_with?( "_#{kind}.h" ) || p.end_with?( '_impl.h' ) || p.end_with?( '_interface.h' ) || p.end_with?( '_types.h' ) }
  { merged: merged, first: forms[0], second: forms[1], alone: alone, header: FW.files.keys.find { |p| p =~ /_(types|interface|impl|implementation)\.h\z/ }, extras: extras_files.transform_values( &:string ) }
end

$failures = Hash.new( 0 )
$examples = {}
def fail!(what, data)
  $failures[what] += 1
  $examples[what] ||= data
end

def structure(w, kind)
  first, second, merged = w.values_at( :first, :second, :merged )
  fail!( :first_not_alone, w ) unless first == w[:alone]
  return fail!( :equal_not_single, w ) unless merged == first if first == second
  return if first == second

  m, a, b = merged.lines, first.lines, second.lines
  expected = a[0, 2] + ["#ifndef #{MACRO}\n"] + a[3..-3] + ["#else\n"] + b[3..-3] + ["#endif\n"] + a[-2..]
  fail!( :layout, w ) unless m == expected
  # every line of the first form keeps its number
  fail!( :line_number, w ) unless (3...(a.size - 2)).all? { |i| m[i] == a[i] }
  fail!( :blank_line_lost, w ) unless a[2] == "\n" && b[2] == "\n"
end

def gcc(dir, file, defines)
  out, err, st = Open3.capture3( 'gcc', '-E', '-P', '-dD', '-undef', '-I', "#{dir}/inc", '-I', "#{dir}/work/a/b/out", *defines.map { |d| "-D#{d}" }, file )
  # builtin definitions (-dD) are the same for every run
  [out.b, err.b, st.success?]
end

def compile_check(dir, w)
  work = "#{dir}/work"
  FileUtils.rm_rf( work )
  out = "#{work}/a/b/out"
  path = w[:header].sub( '/out', out )
  FileUtils.mkdir_p( File.dirname( path ) )
  w[:extras].each do |p, t|
    q = p.sub( '/out', out )
    FileUtils.mkdir_p( File.dirname( q ) )
    File.binwrite( q, t )
  end
  variants = { merged: w[:merged], first: w[:first], second: w[:second] }
  results = {}
  [[], ['REAL_H']].each do |real|
    { first: [], second: [MACRO] }.each do |form, on|
      File.binwrite( path, w[:merged] )
      got = gcc( dir, path, real + on )
      File.binwrite( path, w[form] )
      want = gcc( dir, path, real + on )
      if form == :second
        # the second form's line numbers may differ
        got, want = [got, want].map { |o, e, s| [o.gsub( /(l\d+\[)\d+\]/, '\1]' ), e.gsub( /:\d+(:\d+)?:/, ':' ).gsub( /^\s*\d+ \|.*\n/, '' ), s] }
      end
      fail!( :"gcc_#{form}#{'_real' unless real.empty?}", w.merge( got: got, want: want ) ) unless got == want
      fail!( :first_stops, w.merge( want: want ) ) if form == :first && !want[2]
      fail!( :second_stops_without_real, w.merge( want: want ) ) if form == :second && real.empty? && w[:guard] && !want[2]
      $compiled += 1
      $errored += 1 unless want[2]
    end
  end
end

$compiled = $errored = 0
stats = Hash.new( 0 )
Dir.mktmpdir( 'gen' ) do |dir|
  FileUtils.mkdir_p( "#{dir}/inc/dir" )
  INCLUDE_NAMES.each_with_index { |n, i| File.write( "#{dir}/inc/#{File.basename( n )}", "int from_include_#{i};\n" ) }
  every = [CASES / [SAMPLE, 1].max, 1].max
  CASES.times do |run|
    eol = chance( 0.3 ) ? "\r\n" : "\n"
    name = module_name
    c_module = a_module( eol )
    guard = pick( [nil, 'REAL_H', 'REAL_H'] )
    one = groups( false )
    extras = chance( 0.25 ) ? Extras.new( [T::CFunctionDefinition.new( name: 'xh', code_block: "static inline int xh(void) { return 0; }", origin: :header )] ) : nil
    %i[types interface implementation].each do |kind|
      two = chance( 0.1 ) ? one.dup : groups( kind == :implementation )
      w = begin
        write( kind, name, c_module, guard, one, two, extras )
      rescue StandardError => e
        fail!( :raised, { kind: kind, name: name, error: "#{e.class}: #{e.message}", at: e.backtrace.first( 6 ), module: c_module } )
        next
      end
      if w.nil?
        stats[:no_header] += 1
        next
      end
      w[:guard] = guard
      stats[:headers] += 1
      stats[w[:first] == w[:second] ? :one_form : :two_forms] += 1
      structure( w, kind )
      stats[:error_stops] += 1 if w[:second].include?( "\n#error" )
      compile_check( dir, w ) if (run % every).zero? && run / every < SAMPLE
    end
    stats[:cases] += 1
    stats[:empty_modules] += 1 if c_module.element_sequence.empty?
    stats[:sampled] += 1 if (run % every).zero? && run / every < SAMPLE
  end
end

puts "seed #{SEED}: #{stats.to_h} gcc_comparisons=#{$compiled} gcc_stopped=#{$errored} failures=#{$failures.to_h}"
File.binwrite( "/tmp/out/gen_fail_#{SEED}.dump", Marshal.dump( $examples ) ) unless $failures.empty?
```

The raw-byte run used this added to `item`, before it returns `i`:

```ruby
i.text = i.text.b + " /* \xE9\xB5 */".b if i.respond_to?(:text) && i.text && i.respond_to?(:kind) && i.kind
i.signature = i.signature.b + " /* \xE9 */".b if i.respond_to?(:signature) && i.signature
```

## Source: `macros.rb`

```ruby
# LANG=en_US.UTF-8 bundle exec ruby -I lib /tmp/gen/macros.rb SEED N
require 'digest'
require 'set'
require 'constructor'
require 'ceedling/filesystem/file_path_utils'
require 'ceedling/filesystem/file_wrapper'
seed, n = ARGV.map( &:to_i )
r = Random.new( seed )
atoms = ['a','A','b','z','0','1','9','_','__','-','.','..',' ','  ','(',')','[',']','{','}','+','=',',',';',"'",'&','@','#','$','%','~','!',"\u00e9","e\u0301","\u00c9","\u00df","\u0131","\u5b57",'E1','__STDC','types','extras','ceedling_partial_']
paths = Set.new
while paths.size < n
  dirs = Array.new( r.rand( 0..3 ) ) { r.rand < 0.5 ? %w[lib src a-b a_b a.b Lib 1x].sample( random: r ) : Array.new( r.rand( 1..4 ) ) { atoms.sample( random: r ) }.join }
  base = Array.new( r.rand( 1..(r.rand < 0.02 ? 80 : 8) ) ) { atoms.sample( random: r ) }.join
  next if base == '.' || base == '..'
  paths << (dirs + [base]).join( '/' )
end
u = FilePathUtils.allocate
keywords = %w[auto break case char const continue default do double else enum extern float for goto if inline int long register restrict return short signed sizeof static struct switch typedef union unsigned void volatile while]
by_macro = {}
headers = Set.new
bad = Hash.new( 0 )
paths.each do |p|
  [u.form_partial_types_header_filename( p ), u.form_partial_extras_header_filename( p )].each do |h|
    next unless headers.add?( h )
    m = FileWrapper.generate_partial_macro( 'WANTED', h )
    bad[:identifier] += 1 unless m.ascii_only? && m.match?( /\A[A-Za-z_][A-Za-z0-9_]*\z/ )
    bad[:double_underscore] += 1 if m.include?( '__' )
    bad[:reserved] += 1 if m.match?( /\A(_|E[0-9A-Z]|is[a-z]|to[a-z]|str[a-z]|mem[a-z]|LC_|SIG|INT|UINT)/ ) || keywords.include?( m )
    bad[:shape] += 1 unless m.match?( /\ACEEDLING_PARTIAL_WANTED_[0-9A-F]{8}_/ )
    if by_macro.key?( m )
      bad[:alike] += 1
      puts "ALIKE #{m} #{by_macro[m].inspect} #{h.inspect}"
    end
    by_macro[m] = h
  end
end
File.open( "/tmp/out/macros_#{seed}.c", 'w' ) { |f| by_macro.each_key { |m| f.puts "#define #{m}\n#ifndef #{m}\n#error\n#endif\nint #{m.sub( 'CEEDLING', 'V' )};" } }
puts "paths=#{paths.size} headers=#{headers.size} macros=#{by_macro.size} longest=#{by_macro.keys.map( &:size ).max} failures=#{bad.to_h}"
```

## Source: the collision demonstration

`bundle exec ruby -I lib collrun.rb dv3/uart obp/uart`, with an empty `/tmp/collrun` directory made first.

```ruby
require 'stringio'; require 'fileutils'; require 'constructor'
require 'ceedling/c_extractor/c_extractor_types'
require 'ceedling/filesystem/file_path_utils'; require 'ceedling/filesystem/file_wrapper'
require 'ceedling/generators/generator_partials'; require 'ceedling/includes/includes'
T = CExtractorTypes
fw = Class.new { def mkdir(p) = FileUtils.mkdir_p(p); def open(p, m, &b) = File.open(p, m, &b) }.new
g = GeneratorPartials.new(file_wrapper: fw, file_path_utils: FilePathUtils.allocate, loginator: nil)
none = Partials::IncludeGroups.new
mods = ARGV.each_with_index.map do |name, i|
  v = T::CVariableDeclaration.new(name: "count#{i}", type: 'int', text: "int count#{i} = 0;", decorators: ['static'], origin: :header)
  c = T::CModule.new(variable_declarations: [v], element_sequence: [v])
  real = "REAL_#{i}_H"
  File.write("/tmp/collrun/real#{i}.h", "#ifndef #{real}\n#define #{real}\nstatic int count#{i} = 0;\n#endif\n")
  g.generate_implementation(name: name, c_module: c, function_definitions: [], source_includes: [], header_includes: [],
                            output_path: '/tmp/collrun', include_guard: real, second: none)
  "#{File.dirname(name)}/ceedling_partial_uart_impl.h"
end
# The real header of the second module is already in, as a helper header would bring it
File.write('/tmp/collrun/t.c', "#include \"real1.h\"\n#include \"#{mods[0]}\"\n#include \"#{mods[1]}\"\nint use(void) { return count1; }\n")
system('gcc -fsyntax-only -DCEEDLING_PARTIALS_SECOND_FORM -I /tmp/collrun /tmp/collrun/t.c')
puts "#{ARGV.join(' + ')}: gcc exit #{$?.exitstatus}"
```
