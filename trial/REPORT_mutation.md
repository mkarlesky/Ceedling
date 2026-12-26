Status: partial

# Mutation testing of the two forms of a Partial's headers

## Verdict

Four of six subjects are done. `Partializer` and `TestBuildExecutor` follow. So far no survivor shows a fault in the branch's code. They show gaps in its specs, the largest in `GeneratorPartials`: among them, nothing holds the wanted macro to its module's name, or a header's struct and typedef definitions under it, or a source body out of the `#error`.

| Subject | Mutations | mutant: alive | Survive plain RSpec | Real, with an example | No example needed |
| --- | --- | --- | --- | --- | --- |
| `Partials::TwoForms` | 176 | 5 | 5 | 0 |  5 |
| `Partials::IncludeGroups` | 126 | 4 | 4 | 0 |  4 |
| `PartialHeaderWriter` | 383 | 10 | 10 | 6 |  4 |
| `GeneratorPartials` | 1198 | 134 | 61 | 36 |  25 |
| `Partializer` | pending | | | | |
| `TestBuildExecutor` | pending | | | | |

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

## Not checked

- `Partializer` and `TestBuildExecutor`: still to come.
