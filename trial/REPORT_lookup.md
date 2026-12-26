Status: complete

# Finding a Partial module's files

## What is wrong in the plan, or done differently

1. **A bare name with neither file must not take the searched header in `filepath`.** Point 3 says a bare name "uses" a header the search finds. `w_header_excluded_alone` is that case, and it passes on master. `:files` takes `hal.h` away, the header holds an `#error`, and master builds a degenerate Partial. Using the header in full would stop it, against the rule that nothing stops. So `config.header.filepath` stays nil, and `config.header.searched_filepath` holds the header. The first form stays master's, and the second form can add the header. **For the lead: `searched_filepath` can be set where the source is nil too.** That happens for a bare name alone. A module named by directory with neither file takes the header in `filepath`, as the plan says.
2. **The search can find a header for a bare name that today's lookup misses.** `:files` ↳ `:include` with `-:` takes a header out of the collection, but the search lists directories, so it still finds it. This is the route I found. The same holds for a name with a directory.
3. **B1's advice in the plan's own example needs the second form.** With `:include: [lib/drivers, src]`, `src/drivers/sensor.h` is in no collection. Once the advice is followed, the lookup finds no header, and only the search finds it through `.`. After my commit alone, a Partial that needs the header's types still stops there. With the prototype's second form every such project passes. Where `src/drivers` is itself a search path, the advice works with my commit alone.
4. **B1's advice fails where the test also includes the module's real header.** `#include "drivers/sensor.h"` in the test still links `lib/drivers/sensor.c` by name. Before the change that file counts as the module's original and stays out of the link. Once the Partial is named `src/drivers`, it no longer does, and the link stops with `multiple definition of 'sensor_read'`. This is the case the plan lists under "What stays broken". The code that writes B1 doesn't see the test's `#include`s, so it can't drop the advice there. You may want a sentence in the docs, or to hand it the includes.
5. **B1's reason names the search path.** The text says `'lib/drivers/' comes first`, where the plan's says `'lib/'`. In the plan's project the search path is `lib/drivers`. The clause is left out where search order didn't decide, for instance where both headers lie below `.` or `src`, or where `:files` alone adds the header.

## Choices where the plan was open

- **The macro is worked out, not recorded.** `tests.type` and `mocks.type` each come from one macro, and a module with a directory comes from the `_AT` form. So the name is exact, but its arguments are the module's canonical ones. `TEST_PARTIAL_MODULE_AT(./drivers, sensor)` prints as `(drivers, sensor)`, and `TEST_PARTIAL_MODULE_AT(., sensor)` prints as `TEST_PARTIAL_MODULE(sensor)`. Recording the text would need a field set in `partializer_config.rb`.
- **A module both tested and mocked** is named by its test directive, and B1 says "may test a Partial of the wrong module". The advice covers both, since it says "each Partial directive".
- **B1's advice for a bare name** can't say "write X for Y". It says ``write the `_AT` form of each Partial directive for this module, as in TEST_PARTIAL_PUBLIC_MODULE_AT(src/drivers, sensor)``.
- **B1 gives no advice** where none would work: the header lies outside the project, the longer name would find another header by the lookup or by the compiler, or it would lose the source. The last is a project with headers and sources in trees of their own. The message then ends with its note.
- **B1 compares files, not text.** Two spellings of one file, or one reached through a symlink, give no message.
- **B1 speaks of the header's own extension.** A `.hpp` the compiler would find is no rival of a `.h`, since the text differs.
- **B2 names one text for each header extension**, as in `'drivers/sensor.h' or 'drivers/sensor.hpp'`.
- **B2 says "This test can't be built"** where no test path is given. Only a spec calls it so.
- **The planner** keeps the file at the same path with another extension, whether the lookup by name found it or the test already lists it, as through `TEST_SOURCE_FILE()`. Both build to one object, and listing both stops a build.
- **A module that resolved to a header alone** keeps the source a lookup by name finds, as today. Dropping it could stop a project.
- `lib/ceedling/partials/README.md` may want a line on `searched_filepath`. I left it, since the task doesn't name it. `objects.yml` needed no change.

## Existing examples changed

- `test_build_planner_spec.rb`, "resolves each Partial module against this test's own ordered header list": the call it pins gained `search:`.
- `test_build_planner_spec.rb`, "with a Partial whose original source is among the sources": its double gained `source`. The plan foresaw this.
- `partializer_spec.rb`, "raises when it names no file, neither a header nor a source": it gained a stub for the header extensions, which the new text names. What it expects is the same.

## What my commit alone changes in my projects

36 projects, 72 builds with gcc 13. Two stop, both by the plan: `t_link_by_name` and `w_link_option` (`as_is`).

| Project | Change |
| --- | --- |
| `m_b2_option` | Fixed. The header the search finds is used in full |
| `n_1459_two_drivers` (`listed`) | Fixed. `lib/drivers/sensor.c` no longer links beside the Partial |
| `w_same_named_real_header` (`partial`) | Fixed, for the same reason. `header_too` still fails, as the plan says |
| `join_include_path_dot`, `join_lib_beside`, `join_vendor_trailing`, `m_b1_first` | B1 is logged. The build is the same |
| `m_b2_before`, `m_b2_mock` | Still refused, with B2's text |
| `m_b1_option_dot`, `n_1459_pragma`, `n_1459_two_drivers` (`dot`, `dot_src_first`), `n_1459_two_drivers_private`, `t_1459_paths` (all but `glob` and `listed`), `t_join_not_alone`, `w_1459_fallback`, `w_1459_flag` (`directive`), `w_1459_routes` | Still fail. The searched header waits for the second form |
| `m_b1_option`, `w_1459_flag` (`flag`) | Still fail, and no header is found |
| `join_case_slip`, `t_1459_paths` (`glob`, `listed`), `t_join_inline_after`, `t_join_ints_only`, `t_join_opaque_dup`, `t_join_real_after`, `t_join_support_header`, `w_asm_beside`, `w_gcov_asm`, `w_header_excluded`, `w_header_excluded_alone`, `w_link_bare`, `w_link_option` (`path`, `path_below`), `w_src_*` | Same result, same objects, same headers read |

## The advice, followed

`trial/lookup/advice.rb` builds a project, reads the notice's last line, edits the test and `:include` as it says, and builds again. It covers the module, `PUBLIC`, `PRIVATE`, `ALL` and `ALL` with a `CONFIG` forms, the three mock forms, and a module both tested and mocked, over six layouts. The second build must pass and log no such notice.

- My commit for both builds: 33 of 46 pass. The other 13 are the `dir_dot`, `dir_joins` and `dir_slash` layouts, where the header is found by the search alone (point 3 above).
- My commit first, then the prototype for the second build: 46 of 46 pass.

`TEST_PARTIAL_CONFIG_AT` changes with the others, since the advice says "each Partial directive for this module".

B2's second option was followed in `m_b2_option`, and passes. Its first option is a spelling check.

## Planted faults

`trial/lookup/faults.rb` plants each and runs the examples. All are caught. Three survived at first, and each gained an example. One more showed that a check was needless, and I took the check out.

| Fault | An example that caught it |
| --- | --- |
| search ignored for a missing header | where the lookup finds no header keeps the header the search finds apart from a Partial built from its source |
| header taken in full beside a source | where the lookup finds no header keeps the header the search finds apart from a Partial built from its source |
| header taken in full for a bare name | where the lookup finds no header keeps the header the search finds apart for a bare name with no source |
| header always kept apart | where the lookup finds no header takes the header the search finds for a module named by directory with no source |
| searched beside a found header | records no searched header beside one the lookup finds |
| first extension only | where the lookup finds no header looks for each header extension |
| trailing match counts as a join | where the lookup finds no header records no header that only the end of its path matches |
| path not normalized | where the lookup finds no header keeps the header the search finds apart from a Partial built from its source |
| text of the first extension | where the compiler would read another header keeps the header it found and says which one the compiler reads |
| same file by text | where the compiler would read another header says nothing where both are one file through a symlink |
| symlinks not followed | where the compiler would read another header says nothing where both are one file through a symlink |
| test and mock swapped | where the compiler would read another header keeps the header it found and says which one the compiler reads |
| logged every time | where the compiler would read another header keeps the header it found and says which one the compiler reads |
| test in the cause | where the compiler would read another header logs a notice once for its cause, which leaves out the test |
| order claimed on a tie | where the compiler would read another header leaves search order out where it didn't decide |
| order never claimed | where the compiler would read another header keeps the header it found and says which one the compiler reads |
| advice for a climbing path | where the compiler would read another header with no advice that works offers none for a header beside the project's directory |
| advice though the lookup differs | where the compiler would read another header with no advice that works offers none for a header directly in the project's directory |
| advice though the compiler differs | where the compiler would read another header with no advice that works offers none where the compiler would read another header for the longer text |
| advice only for a collected header | where the compiler would read another header offers the longer name of a header the lookup's collection doesn't hold |
| advice though the source is lost | where the compiler would read another header with no advice that works offers none where the longer name would find no source |
| bare name gets the directory advice | where the compiler would read another header offers a bare name the directive that takes a directory |
| dot always advised | where the compiler would read another header leaves '.' out of its advice where the new text joins a search path already |
| dot never advised | where the compiler would read another header keeps the header it found and says which one the compiler reads |
| mock directive never named | where the compiler would read another header says a Mock Partial may mock the wrong module |
| scope left out | where the compiler would read another header says a Mock Partial may mock the wrong module |
| bare directive with _AT | where the compiler would read another header offers a bare name the directive that takes a directory |
| refuses a bare name | a module named by directory doesn't raise for a bare module name that matches no file |
| refuses a source alone | a module named by directory resolves a module with a source and no header |
| refuses a header alone | a Partial that only mocks public functions never looks up a source when a header declares its functions, whichever way its module was named |
| never refuses | a module named by directory raises when it names no file, neither a header nor a source |
| one extension named in the refusal | where a module named by directory has neither file names the test and its directive, what was looked for, and what to change |
| search not passed | #stage_determine_files when the project has Partials enabled resolves each Partial module against this test's own ordered header list |
| source by name kept | #extract_sources with a testable Partial whose module resolved to a source takes that source over a same-named one a lookup by name finds |
| no source drops the named one | #extract_sources includes the original sources of testable Partials, but not those of mock Partials |
| resolved source always | #extract_sources with a testable Partial whose module resolved to a source keeps the file a lookup by name finds at the same path with another extension |
| listed files not weighed | #extract_sources with a testable Partial whose module resolved to a source keeps a file the test already lists at the same path with another extension |
| named file not weighed | #extract_sources with a testable Partial whose module resolved to a source keeps the file a lookup by name finds at the same path with another extension |
| nil not dropped | #extract_sources with a testable Partial whose module resolved to a source takes that source where a lookup by name finds none |
| paths compared as text | #extract_sources with a testable Partial whose module resolved to a source keeps the file a lookup by name finds at the same path with another extension |
| order claimed with no search path | where the compiler would read another header leaves search order out for a header below no search path |
| advice for an absolute path | where the compiler would read another header with no advice that works offers none for a header on another drive |
| advice weighs a source never used | where the compiler would read another header offers the longer name where the module needs no source |

## Random projects

`trial/lookup/random.rb MASTER BRANCH OUTDIR --runs N` builds random projects with both checkouts. Each has two to four directories that hold a `uart` module or part of one, headers named `.h` and `.hpp`, and one test. It draws `:paths` that begin at `.`, a tree or `tree/**`, spelled plainly, with `./` or absolute, along with `TEST_INCLUDE_PATH()`, `:files` additions and removals, bare and directory names, and the test and mock forms. A run's number and the seed repeat a project.

It compares what each build compiled and linked, and every generated Partial's text. It also asks gcc which header the module's text reaches, with the build's own `-I` options, and checks the recorded header, B1 and B1's advice against that answer.

1,000 projects, seed 1459:

| Master, then my commit | Projects |
| --- | --- |
| Both pass | 780 |
| Fails, then passes | 21 |
| Both fail | 199 |
| Passes, then fails | **0** |

- **Both pass, with a difference: 26.** Each is the same. Master also compiled and linked the source of another `uart` module, and my commit doesn't. The generated Partials are the same text in all 780.
- **Fails, then passes: 21.** In 16, the generated Partials are the same, and what changed is the `uart` source linked beside them. In 5 (runs 196, 349, 390, 864 and 880), the module has the header the search finds, used in full.
- **Both fail, with another error: 37.** 31 are B2's new text. The other 6 (runs 29, 70, 284, 513, 656 and 758) are modules master refused. The search now finds their header, and the build stops later: twice for a function a `CONFIG` names, three times at the link, and once at a compile.
- **B1 came 50 times,** each time where gcc reads another file and never elsewhere. 38 gave advice. Following it brought in the header it names, kept the source and ended the message, 38 times out of 38. This check reads the files each module resolved to. It doesn't ask that the build pass.
- **A searched header was recorded in 78,** each the one gcc reads.
- The project the generator didn't draw is `t_link_by_name`'s, where the source linked by mistake is needed. No other kind of stop showed.

The harness was tested too. A header taken in full beside a source, a missing B1, and advice without its `.` were each reported. So was a stop, with the two checkouts swapped.

Its first 200 runs listed five projects as "no module resolved". Both checkouts stop there before any lookup finishes, for an `#include` no search path reaches. I narrowed that rule, and the five no longer show when run again.

## What I ran

- `rspec spec/units`: 8204 examples, 0 failures.
- `rspec spec/integration`, with `PARTIALS_GENERATION_CC=gcc-14`: 1167 examples, 0 failures, 15 pending.
- The contract tier: 767 examples, 0 failures, 72 pending. No row changed.
- RuboCop on the five files: no offenses. Master has none there either.
- All 235 trial projects with gcc 13, 556 builds on each checkout, rebuilds included: only `t_link_by_name` and `w_link_option` (`as_is`) stop. The 199 projects that aren't mine show no difference at all.
- System specs that build Partials: `sibling_header_collision`, `partials_delta_builds`, `header_search_paths`, `partial_originals`, `partials_carry`, `mocks_partials_configuration_validation`, `partials_function_pointers`, `partials_macro_decorators` and `test_source_file_directive`. 135 examples, 0 failures.
- A project whose directory is also reached through a symlink: no B1.

## What I did not check

- **The lead's second form.** The searched header does nothing until it lands. I used the prototype in its place, for B1's advice alone.
- **Trial and random projects with gcc 14 or clang.** The lookup runs before any compile, so I expect no difference.
- **Windows and macOS,** and Ruby 3.0. I ran 3.3, and used no newer API that I know of.
- **The random generator draws no assembly, no symlinks, no `:support` headers and one test for each project.** The first is covered by `w_asm_beside`, `w_gcov_asm` and `w_src_asm`.
- **The other system specs,** such as the deployment and gcov ones.
- **A directory named in a directive that the compiler rewrites,** such as `linux`, which gcc defines as `1`. B1 could advise one. That is a limit of the `_AT` macros today.
