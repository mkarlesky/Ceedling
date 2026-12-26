Status: complete

# Mutation testing of the two forms of a Partial's headers

## Verdict

**No survivor shows a fault in the branch's code. They show gaps in its specs**, and 27 examples below catch every survivor but those that change nothing built: the same behavior, a debug log line, or a spare file. 137 of the mutations mutant reported alive failed their spec under plain RSpec, so they were not survivors.

The gaps that matter most, since a regression there could make a test pass wrongly or a build go stale:

- `searched_header` given a header where only *some* items give storage or a body (P6, P7).
- A mocked module that includes its own header must still move ahead of real headers (P8).
- A header's struct and typedef definitions must stand aside, and a module with only objects must stop only a real header that came first (E3 to E5).
- A source body must not stop the second form of an interface (E6).
- The second form's `.d` file must survive to be taken, and isolated dependencies must be added (T1 to T3).

mutant also cannot test two subjects as set up: `PartialHeaderWriter` has no spec naming it, and it finds nothing in `Partials::IncludeGroups` and reports 100% coverage.

| Subject | Mutations | mutant: alive | Survive plain RSpec | Real, with an example | No example needed |
| --- | --- | --- | --- | --- | --- |
| `Partials::TwoForms` | 176 | 5 | 5 | 0 |  5 |
| `Partials::IncludeGroups` | 126 | 4 | 4 | 0 |  4 |
| `PartialHeaderWriter` | 383 | 10 | 10 | 6 |  4 |
| `GeneratorPartials` | 1198 | 134 | 61 | 36 |  25 |
| `Partializer` | 1667 | 147 | 83 | 18 |  65 |
| `TestBuildExecutor` | 722 | 41 | 41 | 19 |  22 |

## What was run

Ruby 3.3.6, mutant 0.17.1, 4 processors, on `origin/base/m4b-done`. The five spec files passed before mutation: 13, 104, 5, 255 and 199 examples, no failures. `rake mutation:setup` installed mutant.

mutant was run with the command `rake mutation:run` builds, called directly so that several methods could be named at once, one worktree a subject:

```shell
LANG=en_US.UTF-8 BUNDLE_GEMFILE=tools/mutation/Gemfile bundle exec mutant run --usage opensource --jobs N \
  --include lib --include bin --include lib/ceedling --include spec/support \
  --require rspec/core --require spec_helper --require <file> \
  --integration rspec --integration-argument <spec> -- <subjects>
```

Three things the tooling needs, none changed on this branch:

- **Locale.** Without a UTF-8 `LANG`, mutant stops with `EncodingError: invalid byte sequence in US-ASCII` on a source file holding non-ASCII text.
- **`PartialHeaderWriter` has no spec that names it,** so mutant selects no test for it. For this run only, `generator_partials_spec.rb`'s `describe` was given `mutant_expression: 'PartialHeaderWriter*'`.
- **`Partials::IncludeGroups` gives 0 subjects,** because its methods are written in the block of `Struct.new`. For this run only, the block was rewritten as `class IncludeGroups` reopening the Struct. Run as the task's table gives it, it reports 100% coverage of nothing.

Every survivor mutant listed was then applied to the source by a script (the mutant diff applied to the unparsed method, which replaced the method in the file) and its spec run under plain RSpec. Every listed mutation applied. No run had a timeout. The examples below were then added and the survivors applied again.

## Partials::TwoForms

All 5 survivors change no behavior, so none needs an example.

- Four drop an explicit `return` from a last expression (`merge`, `attempts`, `second_attempt`, `second?`).
- `second_attempt`: `values_at` to `fetch_values`. Every compile's arguments hold `:defines` and `:dependencies`.

## Partials::IncludeGroups

All 4 survivors change no behavior: three drop an explicit `return` (`split`, `to_a`, `to_record`), and `includes[0...index]` to `includes[nil...index]` is the same range.

## PartialHeaderWriter

The examples go in a `describe PartialHeaderWriter` block, opened like this:

```ruby
require 'spec_helper'
require 'stringio'
require 'ceedling/generators/partial_header_writer'

describe PartialHeaderWriter do
  let(:io)     { StringIO.new }
  let(:writer) { described_class.new( io: io, name: 'x.h' ) }
```

#### W1: held macros lose the blank line before the includes that follow them. Changes the header's layout only. `following_includes` is unchanged by the branch

3 survivor(s). Each was seen to make this example fail, and it passes on the branch.

```diff
# following_includes
-  if (@written && !@last_was_function) || macros.any?
+  if (@written && !@last_was_function)
# following_includes
-  if (@written && !@last_was_function) || macros.any?
+  if (@written && !@last_was_function) || nil
# following_includes
-  if (@written && !@last_was_function) || macros.any?
+  if (@written && !@last_was_function) || false
```

```ruby
it "sets held macros apart from the includes that follow them, even as the first content" do
  writer.following_includes( ['#include "a.h"'], macros: [Struct.new( :text ).new( '#define A 1' )] )

  expect( io.string ).to eq( %(#define A 1\n\n#include "a.h"\n\n) )
end
```

#### W2: a second blank line after a function. Changes the header's layout only. `following_includes` is unchanged by the branch

1 survivor(s). Each was seen to make this example fail, and it passes on the branch.

```diff
# following_includes
-  if (@written && !@last_was_function) || macros.any?
+  if (@written) || macros.any?
```

```ruby
it "adds no second blank line between a function and the includes after it" do
  writer.function( 'void f(void)' )
  writer.following_includes( ['#include "a.h"'] )

  expect( io.string ).to eq( %(void f(void);\n\n#include "a.h"\n\n) )
end
```

#### W3: a header without a guard gets `#ifndef ` with no name around its `#error`. Changes behavior: the compile still fails, on a malformed directive as well as the message

2 survivor(s). Each was seen to make this example fail, and it passes on the branch.

```diff
# _stop
-  @io << (if wanted
+  @io << (if true
# _stop
-  @io << (if wanted
-    "#ifndef #{wanted}\n#{error}#endif\n\n"
-  else
-    "#{error}\n"
-  end)
+  @io << ("#ifndef #{wanted}\n#{error}#endif\n\n")
```

```ruby
it "stops the compile outright where the real header has no guard" do
  writer.preamble( nil, [], clashes: ['count'] )

  error = %(#error "The real header defines count, and may come before this one")
  expect( io.string ).to match( /\A#ifndef (\S+)\n#define \1\n\n#{Regexp.escape( error )}\n\n\z/ )
end
```

**No example needed (4):**

- `initialize` drops `@written = false` or `@last_was_function = false` (2): `nil` reads as `false`.
- `initialize` starts `@last_was_function` as `true` (1): every read of it also needs `@written`, which the first write sets along with it.
- `preamble` passes `wanted` for `include_guard && wanted` (1): `GeneratorPartials#_wanted` gives `nil` without a guard.

## GeneratorPartials

The examples go in the `context "second form"` block of `spec/units/generators/generator_partials_spec.rb`, whose helpers they use.

#### E1: the wanted macro no longer names its module, so two modules would share it. Changes behavior

6 survivor(s). Each was seen to make this example fail, and it passes on the branch.

```diff
# generate_interface
-  forms = _forms([includes, following_includes], second, name:, c_module:, include_guard:, clashes: _header_bodies(c_module, function_declarations))
+  forms = _forms([includes, following_includes], second, name: nil, c_module:, include_guard:, clashes: _header_bodies(c_module, function_declarations))
# generate_implementation
-  forms = _forms([header_includes, header_following_includes], second, name:, c_module:, include_guard:, clashes: _header_objects(c_module))
+  forms = _forms([header_includes, header_following_includes], second, name: nil, c_module:, include_guard:, clashes: _header_objects(c_module))
# generate_types
-  forms = _forms([includes, following_includes], second, name:, c_module:, include_guard:)
+  forms = _forms([includes, following_includes], second, name: nil, c_module:, include_guard:)
# _wanted
-  return FileWrapper.generate_partial_macro("WANTED", @file_path_utils.form_partial_types_header_filename(name))
+  return FileWrapper.generate_partial_macro("WANTED", @file_path_utils.form_partial_types_header_filename)
# _wanted
-  return FileWrapper.generate_partial_macro("WANTED", @file_path_utils.form_partial_types_header_filename(name))
+  return FileWrapper.generate_partial_macro("WANTED", @file_path_utils.form_partial_types_header_filename(nil))
# _forms
-  options = { wanted: _wanted(name, c_module, include_guard), clashes:, closing: second.closing }
+  options = { wanted: _wanted(nil, c_module, include_guard), clashes:, closing: second.closing }
```

```ruby
it "names each header's note after its own module" do
  allow(@file_path_utils).to receive(:form_partial_types_header_filename) { |name| "#{name}_types.h" }
  c_module = types_module( statement( :typedef, 'typedef int a_t;', :header ) )
  common   = { name: 'sensor', c_module: c_module, output_path: '/out', include_guard: 'SENSOR_H', second: second }

  @generator.generate_types( **common, includes: first )
  @generator.generate_interface( **common, function_declarations: [], includes: first )
  @generator.generate_implementation( **common, function_definitions: [], source_includes: [], header_includes: first )

  %w[types interface implementation].each do |kind|
    expect( second_form( "/out/sensor_#{kind}.h" ) ).to include( "#define #{wanted}\n" )
  end
end
```

#### E2: a header defining only macros now gets a wanted macro. Changes the text, not what compiles

4 survivor(s). Each was seen to make this example fail, and it passes on the branch.

```diff
# _header_type?
-  return (TYPE_KINDS.include?(item.kind) && !(item.kind == :aggregate && item.type_name))
+  return (!(item.kind == :aggregate && item.type_name))
# _header_type?
-  return (TYPE_KINDS.include?(item.kind) && !(item.kind == :aggregate && item.type_name))
+  return (TYPE_KINDS && !(item.kind == :aggregate && item.type_name))
# _header_type?
-  return (TYPE_KINDS.include?(item.kind) && !(item.kind == :aggregate && item.type_name))
+  return (true && !(item.kind == :aggregate && item.type_name))
# _header_type?
-  return (TYPE_KINDS.include?(item.kind) && !(item.kind == :aggregate && item.type_name))
+  return (item.kind && !(item.kind == :aggregate && item.type_name))
```

```ruby
it "notes nothing for a header that defines no type, object or body" do
  errors( :implementation, statement( :macro, '#define A 1', :header ) )

  expect( files['/out/sensor_implementation.h'].string ).not_to include( wanted )
end
```

#### E3: a header's struct definition no longer stands aside. Changes behavior: it is defined twice where the real header came first

3 survivor(s). Each was seen to make this example fail, and it passes on the branch.

```diff
# _header_type?
-  return (TYPE_KINDS.include?(item.kind) && !(item.kind == :aggregate && item.type_name))
+  return (TYPE_KINDS.include?(item.kind) && !(item.kind == :aggregate))
# _header_type?
-  return (TYPE_KINDS.include?(item.kind) && !(item.kind == :aggregate && item.type_name))
+  return (TYPE_KINDS.include?(item.kind) && !(item.kind == :aggregate || item.type_name))
# _header_type?
-  return (TYPE_KINDS.include?(item.kind) && !(item.kind == :aggregate && item.type_name))
+  return (TYPE_KINDS.include?(item.kind) && !(item.kind == :aggregate && item))
```

```ruby
it "has a header's struct definition stand aside too" do
  form = generate_types( types_module( statement( :aggregate, 'struct node { int v; };', :header ) ) )

  expect( form ).to include( "#ifdef #{wanted}\nstruct node { int v; };\n#endif" )
end
```

#### E4: a header's typedef that names its type no longer stands aside. Changes behavior, as E3

3 survivor(s). Each was seen to make this example fail, and it passes on the branch.

```diff
# _header_type?
-  return (TYPE_KINDS.include?(item.kind) && !(item.kind == :aggregate && item.type_name))
+  return (TYPE_KINDS.include?(item.kind) && !(item.type_name))
# _header_type?
-  return (TYPE_KINDS.include?(item.kind) && !(item.kind == :aggregate && item.type_name))
+  return (TYPE_KINDS.include?(item.kind) && !(item.kind && item.type_name))
# _header_type?
-  return (TYPE_KINDS.include?(item.kind) && !(item.kind == :aggregate && item.type_name))
+  return (TYPE_KINDS.include?(item.kind) && !(:aggregate && item.type_name))
```

```ruby
it "has a typedef that names its type stand aside" do
  form = generate_types( types_module( statement( :typedef, 'typedef int a_t;', :header, type_name: 'a_t' ) ) )

  expect( form ).to include( "#ifdef #{wanted}\ntypedef int a_t;\n#endif" )
end
```

#### E5: a header whose only definitions are objects gets no wanted macro, so the second form always stops. Changes behavior

3 survivor(s). Each was seen to make this example fail, and it passes on the branch.

```diff
# _wanted
-    _header_type?(item) || _header_object?(item) || _header_body?(item)
+    _header_type?(item) || _header_body?(item)
# _wanted
-    _header_type?(item) || _header_object?(item) || _header_body?(item)
+    _header_type?(item) || nil || _header_body?(item)
# _wanted
-    _header_type?(item) || _header_object?(item) || _header_body?(item)
+    _header_type?(item) || false || _header_body?(item)
```

```ruby
it "stops only a real header that came first where storage is all it defines" do
  expect( errors( :implementation, header_items[:variable] ) ).to start_with( "#ifndef #{wanted}\n#error" )
end
```

#### E6: a mocked function with its body in the source stops the second form. Changes behavior

3 survivor(s). Each was seen to make this example fail, and it passes on the branch.

```diff
# _header_body?
-  return (item.is_a?(CExtractorTypes::CFunctionDefinition) && item.origin == :header)
+  return (item.is_a?(CExtractorTypes::CFunctionDefinition))
# _header_body?
-  return (item.is_a?(CExtractorTypes::CFunctionDefinition) && item.origin == :header)
+  return (item.is_a?(CExtractorTypes::CFunctionDefinition) && item.origin)
# _header_body?
-  return (item.is_a?(CExtractorTypes::CFunctionDefinition) && item.origin == :header)
+  return (item.is_a?(CExtractorTypes::CFunctionDefinition) && :header)
```

```ruby
it "doesn't stop for a mocked function whose body is in the source" do
  body = CExtractorTypes::CFunctionDefinition.new( name: 'twice', signature: 'int twice(int a)', body: '{ return a; }', origin: :source )

  expect( errors( :interface, body, mocked: [Partials::FunctionDeclaration.new( name: 'twice', signature: 'int twice(int a)' )] ) ).to be_nil
end
```

#### E7: a macro invocation is written into the types header. Changes behavior

6 survivor(s). Each was seen to make this example fail, and it passes on the branch.

```diff
# _write_type_item
-  unless TYPE_KINDS.include?(item.kind)
-    return
-  end
+  nil
# _write_type_item
-  unless TYPE_KINDS.include?(item.kind)
+  unless TYPE_KINDS
# _write_type_item
-  unless TYPE_KINDS.include?(item.kind)
+  unless true
# _write_type_item
-  unless TYPE_KINDS.include?(item.kind)
+  unless item.kind
# _write_type_item
-    return
+    nil
# _write_type_item
-  unless TYPE_KINDS.include?(item.kind)
-    return
-  end
```

```ruby
it "leaves a macro invocation out of the types header" do
  form = generate_types( types_module( statement( :typedef, 'typedef int a_t;', :header ), statement( :invocation, 'DEFINE_POOL(4);', :header ) ) )

  expect( form ).not_to include( 'DEFINE_POOL' )
end
```

#### E8: an empty set of extras still sets the extras note. Changes the header's text

2 survivor(s). Each was seen to make this example fail, and it passes on the branch.

```diff
# generate_interface
-  flag = if (include_guard && extras && !extras.empty?)
+  flag = if (include_guard && extras)
# generate_interface
-  flag = if (include_guard && extras && !extras.empty?)
+  flag = if (include_guard && extras && !false)
```

```ruby
it "sets no extras note where there are no extras" do
  @generator.generate_interface( name: 'sensor', c_module: types_module, output_path: '/out', function_declarations: [], includes: [],
                                 include_guard: 'SENSOR_H', extras: Partials::InterfaceExtras.new( items: [] ) )

  expect( files['/out/sensor_interface.h'].string ).to include( "\n\n#define SENSOR_H\n" )
  expect( files['/out/sensor_interface.h'].string ).not_to include( 'WANTED' )
end
```

#### E9: the extras are no longer held under the note the interface sets. Changes behavior

2 survivor(s). Each was seen to make this example fail, and it passes on the branch.

```diff
# generate_interface
-  extras_h = generate_extras(name:, extras:, c_module:, output_path:, flag:)
+  extras_h = generate_extras(name:, extras:, c_module:, output_path:)
# generate_interface
-  extras_h = generate_extras(name:, extras:, c_module:, output_path:, flag:)
+  extras_h = generate_extras(name:, extras:, c_module:, output_path:, flag: nil)
```

```ruby
it "puts an interface's extras under the note it sets" do
  helper = CExtractorTypes::CVariableDeclaration.new( name: 'port', type: 'int', text: 'int port;', decorators: ['extern'], origin: :header )
  @generator.generate_interface( name: 'sensor', c_module: types_module, output_path: '/out', function_declarations: [], includes: [],
                                 include_guard: 'SENSOR_H', extras: Partials::InterfaceExtras.new( items: [helper] ) )

  flag = FileWrapper.generate_partial_macro( 'WANTED', 'sensor_extras.h' )
  expect( files['/out/sensor_extras.h'].string ).to include( "#ifdef #{flag}\n" )
end
```

#### E10: the caller's list of later includes is emptied. Changes behavior: `PartialsManager` passes these lists in

2 survivor(s). Each was seen to make this example fail, and it passes on the branch.

```diff
# generate_types
-    write_types(writer, c_module, groups.following.dup, **options)
+    write_types(writer, c_module, groups.following, **options)
# generate_header
-  following = following_includes.dup
+  following = following_includes
```

```ruby
it "leaves the lists of later includes as they were given" do
  c_module = types_module( statement( :typedef, 'typedef int a_t;', :source ) )
  types, impl = [UserInclude.new( 'a.h' )], [UserInclude.new( 'b.h' )]

  @generator.generate_types( name: 'sensor', c_module: c_module, output_path: '/out', following_includes: types )
  @generator.generate_implementation( name: 'sensor', c_module: c_module, output_path: '/out', function_definitions: [],
                                      source_includes: [], header_includes: [], header_following_includes: impl )

  expect( [types.size, impl.size] ).to eq( [1, 1] )
end
```

#### E11: the two forms are no longer built as bytes. Changes behavior for a header holding bytes that are not UTF-8

1 survivor(s). Each was seen to make this example fail, and it passes on the branch.

```diff
# _write_forms
-    StringIO.new("".b).tap { |io|
+    StringIO.new.tap { |io|
```

```ruby
it "writes two forms of a type whose bytes are no valid UTF-8 beside a name that is not ASCII" do
  second.leading = [UserInclude.new( 'gerät.h' )]

  @generator.generate_types( name: 'sensor', output_path: '/out', includes: first, include_guard: 'SENSOR_H', second: second,
                             c_module: types_module( statement( :typedef, "typedef int a_t; /* \xE9 */".b, :header ) ) )

  expect( files['/out/sensor_types.h'].string.b ).to include( "/* \xE9 */".b )
end
```

#### E12: a variable declared twice is named twice in the `#error`. Changes the message only

1 survivor(s). Each was seen to make this example fail, and it passes on the branch.

```diff
# _header_objects
-  }.uniq
+  }
```

```ruby
it "names a variable the header declares twice only once" do
  expect( errors( :implementation, header_items[:variable], header_items[:variable].dup ) ).to include( "defines count, and" )
end
```

**No example needed (25),** none changing behavior:

- An explicit `return` dropped from a last expression or a guard with nothing after it that could run differently: `generate_interface`, `generate_implementation`, `generate_types`, `_wanted`, `_forms`, `_write_forms`, `_extras_flag`, `_header_objects`, `_header_bodies`, `_header_object?`, `_header_body?`, `_header_type?`, `_title`.
- `_write_type_item`, `return held << item` to `held << item`: the next line returns for a macro.
- `is_a?` to `instance_of?` (`_header_type?`, `_header_body?`, `_title`, `_write_type_item`): neither record has a subclass.
- `else nil` dropped (`generate_interface`, `generate_header`): the same value.
- `_forms`: `clashes: []` to `nil`, rejected by the `value.nil?` test beside it. The first form's options `{}` to `nil` or omitted: `**nil` passes no keywords on Ruby 3.3.
- `_title`: `.to_s` dropped or made `.to_str`. A statement reaching it is an invocation, which has a word.

## Partializer

The examples go in `spec/units/partials/partializer_spec.rb`, whose helpers they use: P1 to P4 in the context "where the compiler would read another header", P5 in "with the test's header search", P6 and P7 in "#searched_header", and P8 in "remapping a generated header's includes for its second form".

#### P1: the notice asks for the text with the first header extension, not the found header's. Changes behavior: no notice, or a wrong one, for a `.hpp` header

3 survivor(s). Each was seen to make this example fail, and it passes on the branch.

```diff
# _explain_other_header
-  text = header && _header_texts(_module).find { |candidate|
+  text = header && _header_texts(_module).first { |candidate|
# _explain_other_header
-    File.extname(candidate) == File.extname(header)
+    File.extname(candidate)
# _explain_other_header
-    File.extname(candidate) == File.extname(header)
+    File.extname(header)
```

```ruby
it "asks for the text with the extension of the header it found" do
  @headers = ['lib/drivers/sensor.hpp', 'src/drivers/sensor.hpp']
  explain( header: 'lib/drivers/sensor.hpp' )

  expect(message).to include( 'for #include "drivers/sensor.hpp"' )
end
```

#### P2: the notice blames search order where the header's search path comes later. Changes the message

3 survivor(s). Each was seen to make this example fail, and it passes on the branch.

```diff
# _earlier_search_path
-  if ours.nil? || theirs.nil? || ours >= theirs
+  if ours.nil? || theirs.nil? || ours == theirs
# _earlier_search_path
-  if ours.nil? || theirs.nil? || ours >= theirs
+  if ours.nil? || theirs.nil? || ours.eql?(theirs)
# _earlier_search_path
-  if ours.nil? || theirs.nil? || ours >= theirs
+  if ours.nil? || theirs.nil? || ours.equal?(theirs)
```

```ruby
it "leaves search order out where the header's search path comes later" do
  explain( paths: ['src', 'lib/drivers'] )

  expect(message).to include( "as earlier releases do.\n" )
end
```

#### P3: the search path is named as spelled, not from the project's directory. Changes the message

1 survivor(s). Each was seen to make this example fail, and it passes on the branch.

```diff
# _earlier_search_path
-  return ProjectPaths.relative(ProjectPaths.absolute(search.paths[ours]))
+  return ProjectPaths.relative(search.paths[ours])
```

```ruby
it "names the earlier search path from the project's directory" do
  explain( paths: ['./lib/drivers', 'src'] )

  expect(message).to include( "and 'lib/drivers/' comes first" )
end
```

#### P4: a header that is itself a symlink to the one the compiler reads draws a notice. Changes behavior

1 survivor(s). Each was seen to make this example fail, and it passes on the branch.

```diff
# _same_file?
-  return ProjectPaths.same?(ProjectPaths.canonical(path), ProjectPaths.canonical(other))
+  return ProjectPaths.same?(path, ProjectPaths.canonical(other))
```

```ruby
it "says nothing where the header it found is itself a symlink to the other" do
  allow(ProjectPaths).to receive(:canonical) { |path| path.sub( 'lib/', 'src/' ) }
  explain

  expect(@logged).to be_empty
end
```

#### P5: a module both tested and mocked by its public functions gets no source. Changes behavior. The line is older than the branch

2 survivor(s). Each was seen to make this example fail, and it passes on the branch.

```diff
# populate_filepaths
-    unless !config.tests.present? && config.mocks.type == PUBLIC && !config.header.filepath.nil?
+    unless config.mocks.type == PUBLIC && !config.header.filepath.nil?
# populate_filepaths
-    unless !config.tests.present? && config.mocks.type == PUBLIC && !config.header.filepath.nil?
+    unless !false && config.mocks.type == PUBLIC && !config.header.filepath.nil?
```

```ruby
it "finds the source of a module both tested and mocked by its public functions" do
  config = populate( 'drivers/uart', header: 'src/drivers/uart.h', source: 'src/drivers/uart.c', search: search_of( ['src'], ['src/drivers/uart.h'] ),
                     tests: Partials::PUBLIC, mocks: Partials::PUBLIC )

  expect(config.source.filepath).to eq( 'src/drivers/uart.c' )
end
```

#### P6: a header is included unless every item gives storage. Changes behavior: a test could read its own copy of a variable and pass wrongly

1 survivor(s). Each was seen to make this example fail, and it passes on the branch.

```diff
# searched_header
-  if items.any? { |item|
+  if items.all? { |item|
```

```ruby
it "is nil where only one of the header's items gives something storage" do
  type = CExtractorTypes::CStatement.new( kind: :typedef, text: 'typedef int sensor_t;' )

  expect( searched_header( type, variable( 'static' ) ) ).to be_nil
end
```

#### P7: a mocked module's header is included unless every item is a function body. Changes behavior: the real function could answer for the mock

1 survivor(s). Each was seen to make this example fail, and it passes on the branch.

```diff
# searched_header
-  if config.mocks.type && items.any?(CExtractorTypes::CFunctionDefinition)
+  if config.mocks.type && items.all?(CExtractorTypes::CFunctionDefinition)
```

```ruby
it "is nil where only one of a mocked module's items is a function's body" do
  type = CExtractorTypes::CStatement.new( kind: :typedef, text: 'typedef int sensor_t;' )

  expect( searched_header( type, function( '{ return 2 * a; }' ), mocks: Partials::PUBLIC ) ).to be_nil
end
```

#### P8: a mocked module that includes its own header, or any header, keeps its place behind a real header. Changes behavior: an inline function of the real header could answer for the mock

6 survivor(s). Each was seen to make this example fail, and it passes on the branch.

```diff
# _includes_partial?
-  return (partials.keys - [_module]).any? { |other|
+  return (partials.keys).any? { |other|
# _includes_partial?
-  return (partials.keys - [_module]).any? { |other|
+  return (partials.keys + [_module]).any? { |other|
# _includes_partial?
-  return (partials.keys - [_module]).any? { |other|
+  return (partials.keys - []).any? { |other|
# _includes_partial?
-  return (partials.keys - [_module]).any? { |other|
+  return (partials.keys - [nil]).any? { |other|
# _includes_partial?
-    includes.any? { |include|
-      _names_module?(include, other, partials)
-    }
+    includes.any?
# _includes_partial?
-      _names_module?(include, other, partials)
+      true
```

```ruby
it "moves ahead a mocked module that includes only its own header and unpartialized ones" do
  partials = {
    'module' => config( tests: :public ), 'other' => config( tests: :public ),
    'bus' => config( mocks: :public, includes: ['bus.h', 'stdint.h'] )
  }

  expect( second_forms( ['other.h', 'module.h', 'bus.h'], partials ) ).to eq( [[['bus_interface.h', 'other.h'], []]] )
end
```

**No example needed (65):**

- **Log text only (10).** The `noun` and `test:` the three remaps hand to the OBNOXIOUS include listing, and that listing's `if test`. They change a debug line, nothing built.
- **The same value or code another way (19).** An explicit `return` dropped; `_test_subject`'s ternary as an `if`; `at` or `fetch` for `[]`; `eql?` or `equal?` for `!=` on symbols.
- **`_remap_includes` (18), a private method whose callers rule the difference out.** `test:` made required, and every caller passes it. No `clone`, since `splice_in_replacement` copies before anything is changed. The fallbacks of `own || _includes.size`, since every list holds the module's header or the place held for it, so `own` is never nil. Subtracting `name` from the modules to drop, since the module's own include is gone by then. `raise_on_option` dropped or altered, since `others` is only ever one of the four symbols.
- **`_lead_with_interfaces` (6),** which names to count as kept. The module's own include is gone and every mocked module's real header has been retired, so neither name matches an include.
- **`_earlier_search_path` (4),** the `theirs.nil?` test dropped. `theirs` is the header joined from a search path, so one holds it.
- **`_test_subject` (6),** the text for a nil test. The one caller, `TestBuildPlanner`, passes the test.
- **`_explain_other_header` (1),** `text &&` dropped. `joins?(nil)` is false.
- **`searched_header` (1),** `rescue`'s `return nil` as `nil`: the same value.

## TestBuildExecutor

The examples go in `spec/units/test_build_executor_spec.rb`, in the context "with real headers to isolate" under "in a test with Partials".

#### T1: the second form's `.d` file is removed before it can be taken for the object's own. Changes behavior: a later build could miss a changed header

3 survivor(s). Each was seen to make this example fail, and it passes on the branch.

```diff
# compile_test_file
-  if result.failure
+  if result
# compile_test_file
-  if result.failure
+  if true
# compile_test_file
-  if result.failure
-    discard_second_form_dependencies(isolated || ORIGINAL_ATTEMPT, arg_hash, testable)
-  end
+  discard_second_form_dependencies(isolated || ORIGINAL_ATTEMPT, arg_hash, testable)
```

```ruby
it "leaves the second form's .d file in place to be taken where that form compiles" do
  allow(@executor).to receive(:isolate_sibling_headers).and_return( nil )

  compile( 'test/a_test.c', failure( 'first' ), nil )

  expect( @file_wrapper ).not_to have_received( :rm_f )
end
```

#### T2: what the second form read is not added to the `.d` file when the first compile failed. Changes behavior, as T1

1 survivor(s). Each was seen to make this example fail, and it passes on the branch.

```diff
# compile_test_file
-    return add_isolated_dependencies(result.attempt, arg_hash, testable)
+    return nil
```

```ruby
it "adds what the second form read where the first compile failed too" do
  compile( 'test/a_test.c', failure( 'first' ), failure( 'isolated' ), nil )

  expect( @file_wrapper ).to have_received( :write ).with( 'build/deps', "a.o: real.h\na.o: other.h\n", 'wb' )
end
```

#### T3: the `.d` file is not registered, is registered wrongly, or the method returns what registration returned, which reads as a failure. Changes behavior

7 survivor(s). Each was seen to make this example fail, and it passes on the branch.

```diff
# add_isolated_dependencies
-  @dependinator.register_gcc_deps_file(lasting)
+  nil
# add_isolated_dependencies
-  @dependinator.register_gcc_deps_file(lasting)
+  @dependinator
# add_isolated_dependencies
-  @dependinator.register_gcc_deps_file(lasting)
+  lasting
# add_isolated_dependencies
-  @dependinator.register_gcc_deps_file(lasting)
+  @dependinator.register_gcc_deps_file
# add_isolated_dependencies
-  @dependinator.register_gcc_deps_file(lasting)
# add_isolated_dependencies
-  @dependinator.register_gcc_deps_file(lasting)
+  @dependinator.register_gcc_deps_file(nil)
# add_isolated_dependencies
-  return nil
```

```ruby
it "registers the .d file it added to, and reports no failure" do
  allow(@dependinator).to receive(:register_gcc_deps_file).and_return( :registered )
  attempt = Partials::TwoForms.second_attempt(
    CompilationRetryinator::Attempt.new( name: :isolated_headers, changes: { dependencies: 'build/deps.isolated_retry' } ),
    { defines: [], dependencies: 'build/deps' }
  )

  result = @executor.send( :add_isolated_dependencies, attempt, { dependencies: 'build/deps' }, @testable )

  expect( result ).to be_nil
  expect( @dependinator ).to have_received( :register_gcc_deps_file ).with( 'build/deps' )
end
```

#### T4: a second form that wrote no `.d` file is read all the same. Changes behavior: the build raises on a missing file

8 survivor(s). Each was seen to make this example fail, and it passes on the branch.

```diff
# add_isolated_dependencies
-  unless @file_wrapper.exist_with_retry?(written)
-    return nil
-  end
+  nil
# add_isolated_dependencies
-  unless @file_wrapper.exist_with_retry?(written)
+  unless @file_wrapper
# add_isolated_dependencies
-  unless @file_wrapper.exist_with_retry?(written)
+  unless true
# add_isolated_dependencies
-  unless @file_wrapper.exist_with_retry?(written)
+  unless written
# add_isolated_dependencies
-  unless @file_wrapper.exist_with_retry?(written)
+  unless @file_wrapper.exist_with_retry?
# add_isolated_dependencies
-  unless @file_wrapper.exist_with_retry?(written)
+  unless @file_wrapper.exist_with_retry?(nil)
# add_isolated_dependencies
-    return nil
+    nil
# add_isolated_dependencies
-  unless @file_wrapper.exist_with_retry?(written)
-    return nil
-  end
```

```ruby
it "adds nothing where the second form wrote no .d file" do
  allow(@file_wrapper).to receive(:exist_with_retry?).with( 'build/deps.isolated_retry.second_form' ).and_return( false )

  compile( 'test/a_test.c', failure( 'first' ), failure( 'isolated' ), nil )

  expect( @file_wrapper ).not_to have_received( :write )
end
```

**No example needed (22):**

- **`fetch` for `[]` (11),** on keys every compile's arguments hold, and `testable.paths`, which holds `:build`.
- **An explicit `return` dropped (6).**
- **The isolated attempt's name in `compile_isolated_source` (2).** Nothing asks for that attempt by name.
- **`compile_with_isolated_headers` discards the second form's `.d` file whether or not the compile failed (3).** The only difference is whether a spare `.d.isolated_retry.second_form` file, which no build reads, stays behind.

## Not checked

- No C was compiled. What each survivor does to a real build is reasoned from the code, not run against gcc, clang or the trial projects.
- The integration and system specs, on any tree. A survivor the unit specs miss might be caught there.
- No comparison with `b67fd9d9`.
- Only the methods named in the task for `GeneratorPartials`, `Partializer` and `TestBuildExecutor`.
- Why mutant reports as alive mutations whose spec fails under plain RSpec.
- Each "no example needed" reason was argued from the code. None was tested beyond the survivor passing its spec.
- The examples were run in scratch copies of the specs and are not added to them on this branch.
- `origin/cloud/m4b-guidance` was not included.
