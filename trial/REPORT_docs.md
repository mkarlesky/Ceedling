Status: complete

# Report for docs

## Verdict

- **Both patches are ready.** They apply to `origin/base/m4b-done`, alone or together. Every link they add resolves, anchors included.
- **The developer docs' commit needs corrections.** 21 are below. 15 are to sentences it adds, 5 to sentences it leaves, and 1 to a page it doesn't touch. The ones that would mislead a reader most are the include cycle, the order of forms with isolated headers, and the upgrade sentence.
- **Two of the Changelog's approved sentences were untrue,** and are reworded. See "The Changelog".
- **All advice in the entries works.** None was dropped.
- **One gap is left in #1459.** See "For the lead to decide".

## For the lead to decide

1. **#1459 is fixed only in part.** With `.` alone in `:paths` ↳ `:include`, a Partial still fails with `unknown type name` where its module's header defines a variable, `static const` tables included. So does a mocked module's header that defines a function, as `static inline` helpers do. `Partializer#searched_header` leaves such a header out on purpose. The plan's list of what stays broken doesn't name this. Listing the header's directory cures both (`v6_var`, `v7_mockbody`). I put that in the #1459 entry.
2. **`KnownIssues.md` has no section for the next release.** The patch edits the newest, 1.2.3, as the branch's earlier edit to the `TEST_SOURCE_FILE()` item did. Both items describe master too, except for two cures that need this branch. On master, removing the `#include` doesn't cure the same-named link, since the Partial links the other source by itself. And an `#ifndef` guard doesn't cure a mocked module's types. I ran master, not the 1.2.3 tag. If the 1.2.3 section must describe 1.2.3 alone, move both items to the next one.
3. **One line beyond the brief.** `conventions.md` says "Nothing is added to a Partial's headers, so your test file sees only what the selection gives it." The second form includes real headers, so that is no longer true. The patch says "Nothing carried is added". Drop that hunk if you want the patch to hold only what you listed.
4. **Two pages still call `#pragma once` the only guard that fails.** `conventions.md`, under "A module header without an include guard" and "A mocked header without an include guard", is true but incomplete. I left it alone, as the brief puts the other guards in `KnownIssues.md`.

## The user docs

**Finding a module by its directory.** Your passage table says the join to the search paths comes first and the end of the path is the fallback. The code does the opposite. `populate_filepaths` matches the end of the path first and uses the join only where that finds nothing. Where both find a header and they differ, it keeps the first and logs a notice. The existing sentences in `conventions.md` and `directives.md` are therefore still true. The patch adds the join, the notice, and what a future release will do.

| Checked | How | Result |
|---|---|---|
| `.` finds `src/sensors/soil/Calibration.h` | `v1_doc`, the docs' own example, with one module and with two | Master fails, the branch passes |
| The notice when the two ways differ | `m_b1_first` | Names both headers, and says a future release will use the compiler's |
| The notice's advice | `m_b1_option_dot` | Passes |
| A path that matches no file stops the build | `bare_neither` | Stops |
| The types header is written only for a module with types | `gmocked`, `v4_helpers` | Written for the first, not the second |

**The include guards.** 23 openings of a header, in a tested and in a mocked module, on both checkouts. Ceedling takes the first `#ifndef` whose next line of code is a `#define`, and can use it only if both name the same macro. The table is the branch's.

| Works | Fails |
|---|---|
| `#ifndef X`, `#define X` | `#pragma once`, or no guard |
| `#define X 1` | `#if !defined(X)`, `#if !defined X`, `#if ! defined ( X )`, `#if !X` |
| Comments, blank lines or odd spacing around either line | `#if !defined(X) && !defined(Y)` |
| `#pragma once` ahead of the pair | `#ifdef X`, `#else`, `#define X` |
| An `#include` ahead of the pair | An `#include`, a `#pragma once`, another `#define` or an `#ifdef` block between the two lines |
| A default such as `#ifndef B_SIZE`, `#define B_SIZE 8` ahead of the pair | `#ifndef NO_CHECKS`, `#define CHECKS 1` ahead of the pair |
| | `#define X` at the end of the header |
| | About 2,000 characters of code ahead of the pair |

- With `#pragma once` or no guard, both modules fail with `redeclaration of enumerator`.
- With the others only the mocked module fails, because the real header has to arrive first. A generated header carries `#define X` as a macro, which holds off a real header that comes later.
- A mock leaves the header's helpers behind for `#if !defined(X)` as it does for `#pragma once` (`v4_helpers`).

**The same-named limit is wider than the brief says.** The path in the `#include` makes no difference. `#include "drivers/uart.h"` fails as `#include "uart.h"` does, and so does `hw/uart.h` against `lib/sim/uart.c`, or a second `uart.h` in `lib/drivers`. What decides is which source comes first in `:paths` ↳ `:source`. The patch leaves "with no path" out.

| Way out | Master | Branch |
|---|---|---|
| List `src/**` ahead of `lib/**` | passes | passes |
| Remove the `#include` | fails | passes |
| `TEST_SOURCE_FILE("-:lib/drivers/uart.c")` | passes | passes, with a NOTICE that a future release will stop the build. Not offered |

**Neighboring items still hold.** The items on an include after the header's own types, a source that reaches its header through another, and a module both tested and mocked all fail as described on the branch (`ki_after`, `ki_through`, `ki_both`). The second item is narrower than the fault. A source that includes the other header first, and then its own, fails the same way on both checkouts (`first`).

## The Changelog

The entries open with "Fixed", as every entry in that section does, and name the symptom.

| Approved text | Finding | Now |
|---|---|---|
| "A Partial links the source its directive names." | Untrue. A plain test build never links that source, and the Partial stands in for it | "no longer links a same-named source from another directory" |
| "When a file that uses a Partial fails to compile" | Untrue. Every C file of a test with a Partial gets a second try | "When a C file of a test with a Partial fails to compile" |
| "A plugin … sees both." | True. After a failed first compile the object is absent, which a hook that reads it must allow for (`v5_hook`, `w_hook_object`) | Says so |
| "could define types that its module's real header had already defined" | True only with a guard Partials can use | Links to Known Issues |

| Advice | Followed in | Result |
|---|---|---|
| Name the file with `TEST_SOURCE_FILE()` | `w_link_option` as `lib/drivers/uart.c` and as `drivers/uart.c` | Both pass. The first logs that a future release will stop the build. The second logs that two files match |
| The same, with `.` last in `:paths` ↳ `:source` | `link_dot` | Passes with no such notice |
| List the header's own directory | `v6_var`, `v7_mockbody` | Both pass, and fail without it |
| Give the header an `#ifndef` guard | `gmocked` | Passes |

## Corrections to the developer docs

Each old text occurs once in its file. All 21 were applied to a scratch copy, where every link of those files still resolves. "Added" and "left" say whether the commit wrote the sentence.

### `lib/ceedling/partials/README.md`

**1.** (added) `prioritized_header_files` ranks the project-wide collection. It is not a list of the test’s own headers.

```text
old: A module’s files are looked up by the end of their paths, among the test’s headers and the project’s sources.
new: A module’s files are looked up by the end of their paths, among the project’s headers, in the test’s search order, and the project’s sources.
```

**2.** (added) `_choose_header_advice` can return nil. The notice gave no such advice in 2 of the 11 branch builds that logged it (`join_lib_beside`, `join_vendor_trailing`).

```text
old: A notice names both, and says how to name the module so that both agree.
new: A notice names both. It also says how to name the module so that both agree, where a directive can.
```

**3.** (added) Project `bare_neither`. `TEST_PARTIAL_ALL_MODULE(nosuch)` builds. `MOCK_PARTIAL_ALL_MODULE(nosuch)` stops with `CMock >> No such file or directory`.

```text
old: A module named by directory stops the build. A bare module name doesn’t.
new: A module named by directory stops the build here. A bare module name passes, though a mock of one then fails in CMock.
```

**4.** (added) The commit renamed the flag to a macro in the sentences on both sides of this one.

```text
old: The extras hold their items under that flag.
new: The extras hold their items under that macro.
```

**5.** (added) In this paragraph “the header” has just meant the real header. The code hashes the generated header’s name with its directory.

```text
old: The hash is of the header’s whole relative path, so
new: The hash is of the extras header’s path, directory included, so
```

**6.** (added) `generate_extras` writes one form. The extras header of `v4_helpers` holds no `CEEDLING_PARTIALS_SECOND_FORM`.

```text
old: Each generated header is written in two forms, and the compiler chooses between them.
new: Each generated header except the extras header is written in two forms, and the compiler chooses between them.
```

**7.** (added) `remap_implementation_header_includes` leaves out of the closing group what it has already named. In `w_second_real_inline`, `log`’s and `lock`’s headers name it ahead of their functions.

```text
old: An implementation header ends with every other mocked module’s interface header, so
new: An implementation header includes every other mocked module’s interface header, at its end where nothing earlier does, so
```

**8.** (added) `redir_cycle` and `t_cycle_two_enums` fail in every order with `unknown type name` or an undeclared macro, never with a type defined twice. The first sentence is also garbled.

```text
old: has no include guard Ceedling can read, uses `#pragma once` among them. So is one where two headers include each other and each needs the other’s types.
new: has no include guard Ceedling can read, as with `#pragma once`. Two headers that include each other, and need each other’s types, still leave one without a type it needs.
```

**9.** (added) The generated source has one form. The record holds one list for it.

```text
old: The includes of each generated file, group by group and in both forms, spelled
new: The includes of each generated file, group by group, with those of each header’s second form, spelled
```

**10.** (left) `CACHE_SCHEMA.md` raises the version when the same inputs give different output, and an earlier version’s cache rebuilds everything. A master build directory rebuilt by the branch regenerated its types, implementation and interface headers with no clobber.

```text
old: A Ceedling upgrade that changes what Partials contain leaves existing generated files in place until the build is clobbered.
new: A change to what it writes raises the dependency cache’s version instead, and the next build then regenerates every Partial (see [Dependency Cache Schema Versions](../dependencies/CACHE_SCHEMA.md#when-the-version-changes)).
```

### `lib/ceedling/test_invoker/HEADER_COLLISIONS.md`

**11.** (left) `add_isolated_dependencies` appends to it. In `iso_first_fails`, `test_a.d` holds two rules for `test_a.o` afterward.

```text
old: is what the dependency tracker keeps, unchanged.
new: is what the dependency tracker keeps. What the second form of a Partial’s headers read is added to it, when that form is the one that compiled.
```

**12.** (left) `compile_isolated_source` runs both forms inside one staging. Project `x2_staged` logs one isolated copy of `c.c` and two compiles of it.

```text
old: Each staging lives for one compile and writes nothing to the testable
new: Each staging lives for one object’s compile, both forms of a Partial’s headers included, and writes nothing to the testable
```

**13.** (added) Nothing supports “most”. The extras header has one form.

```text
old: A Partial's own headers resolve most of these collisions. Each is generated in two forms, and
new: A Partial's own headers resolve such a collision where they can. Each except the extras header is generated in two forms, and
```

### `lib/ceedling/test_invoker/PIPELINE.md`

**14.** (added) The extras header, and any header whose forms are equal, holds one.

```text
old: Each generated header holds two forms, and stage 15 tries
new: A generated header can hold two forms, and stage 15 tries
```

**15.** (added) `partial_original` returns the lookup’s file when `resolved` is nil. Project `x3_asm_only`, a header beside `u.s`, leaves `u.o` out of the link as an original.

```text
old: as `copy.s` beside `copy.c`, its file stays.
new: as `copy.s` beside `copy.c`, its file stays. A module that resolved to no source keeps whatever that lookup finds.
```

**16.** (left) `plan` passes the same `collection` to `assemble_partials_config` as `search:`.

```text
old: shares it across the test's mocks and its `#include` validation.
new: shares it across the test's mocks, its `#include` validation and its Partials' headers.
```

**17.** (added) `compile_with_isolated_headers` drops the first form. Project `iso_after_second` logs first form (exit 1), second form (exit 0), then the isolated compile with the second form only.

```text
old: One exception: a test file whose first compile fails with headers to isolate goes straight to the isolated headers, in both forms.
new: A test file with headers to isolate differs in two ways. If its first compile fails, it goes straight to the isolated headers, in both forms. If it compiled only with the second form, the isolated compile uses that form alone.
```

**18.** (added) The same run. That isolated compile starts with the second form.

```text
old: **The first form always goes first, and nothing records which one compiled.**
new: **Each object starts with the first form, and no file records which one compiled.**
```

**19.** (added) A test file with headers to isolate already shows a line of its own for the isolated compile, whose attempt is logged at NORMAL.

```text
old: so the console shows one line for each file.
new: so it adds no line to the console at the default verbosity.
```

**20.** (left) In `iso_after_second` only the second form reaches `src/low/sib.h`, and it is isolated.

```text
old: The headers to isolate come from the `.d` file the first attempt wrote.
new: The headers to isolate come from the object's `.d` file, which holds what the form that compiled read, or the first form when none did.
```

### `docs/mkdocs/development/plugins/plugin-subclass.md`

**21.** (not in the commit) Not in the commit or your list, but untrue on the branch. Project `v5_hook` logged both calls twice for one mock’s source.

```text
old: This pair of methods is called a number
     of times equal to the number of C files in a test or release build.
new: This pair of methods is called once for
     each compile. A test build can compile a C file more than once, as when a file of
     a test with a Partial fails to compile at first.
```

### Your passage table for the developer docs

These rows describe the draft and not this branch. The sentences they cite are true as they stand.

| Passage | Why it holds |
|---|---|
| `HEADER_COLLISIONS.md`, "quote-includes it by name", "with nothing else beside them", `includes_by_name?`, "has no neighbor to find" | The branch doesn't change `QuoteIncludeIsolator`. It matches by name and stages copies flat |
| `HEADER_COLLISIONS.md`, "prepended to its search paths", "records its search paths without the directory", `extract_bare_includes` | No origin directory is appended for headers |
| `partials/README.md`, "The record's lists leave out the types header and the extras header" | `remap_partial_includes` gets no types header for the record |
| `partials/README.md`, "A types header left by an earlier build … is removed" | `generate_types` still writes nothing for a module without types |
| `PIPELINE.md`, "and, when needed, types and extras headers" | The same |
| `partials/README.md`, the shared types file, "A tested module gets an implementation header and source", the guard spoof, the header's macros | True in both forms. Macros stay outside the wanted macro |
| `PATH_HANDLING.md`, `prioritized_header_files` | Still the first lookup, and not a fallback |

Every other sentence the commit adds holds. I ran these: the wanted macro and its name, header types under it and formed types outside, the kept real header, the interface ahead of it, the `#error` with a guard and without one (`x1_unguarded`), the first form's line numbers, one form where two are equal, the first error when both fail, no compile when nothing changed, the `.d` files, and the OBNOXIOUS line.

## Links

The site was built from the branch, and again with the user docs patch, by `mkdocs build --strict`. Both pass. 19,526 links of the built site and 709 of the repository's Markdown were checked, anchors included. The links in the Changelog and Known Issues to `/1.2.0/` were matched to the built pages. The patches add no link that fails. These fail already:

| File | Link |
|---|---|
| `docs/BreakingChanges.md`, `docs/Changelog.md`, `docs/ReleaseNotes.md` | `CeedlingPacket.md` |
| `docs/Changelog.md` | `plugins/command_hooks/README.md`, `plugins/gcov/README.md` |
| `docs/Changelog.md` | `#-Highlights` |

All are in sections for old releases. The "outdated version" banner's `../` link on 109 pages points at the published site's version root, which a local build doesn't have.

There is no requirements file in the repository. I installed what the Rakefile's `docs:install` task names, `mkdocs`, `mkdocs-material` and `mike`.

`/pull/M4b` resolves once the number is in. The four issue links were not opened.

## What I ran

- All 235 trial projects, 478 variants, on master (b67fd9d9) and the branch, with GCC 13. `compare.rb` printed 317 the same, 159 fixed and 2 that stop, `t_link_by_name` and `w_link_option` `as_is`, the settled case. None of the variants that pass on both compiles or reads another file than on master.
- 30 small project files of my own, through `trial/run.rb`. This report names them, and holds what each shows. They are not on this branch.
- An upgrade, by building a project with master and then with the branch over the same build directory. The Partial regenerated and the test passed.

## What I did not check

- Clang, GCC 14, Windows and macOS.
- The specs, the Partials integration specs and gcov, since these patches change no code.
- Fallback preprocessing with the guards above.
- `origin/cloud/m4b-guidance`. The patches quote no message it changes.
- That a failed compile removes an older object file. The entry says a plugin "may find no object file", which the first build showed.
