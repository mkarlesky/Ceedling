Status: complete

# Review of the two forms of Partial headers, against the plan

Reviewed: `origin/base/m4b-done` (13f7f44) against b67fd9d9, and f9c2c469, which waits apart.

## Verdict

**The design holds, and nothing I ran that builds on master stops on the branch. Three orders of compiling a file break a sentence of the plan. I would fix them, or settle them, before the merge:**

1. **A real inline function can run in place of its mock,** and the next build recompiles 5 objects though nothing changed. It takes a test file that needs both isolated headers and the second form. (Finding 1)
2. **A header that only the first form read is forgotten** once the second form compiles. An edit to it rebuilds nothing, and the test still passes where a clean build fails. (Finding 2)
3. **The second form's error is reported,** and not the first's, in one order of attempts. (Finding 3)

None of the three is a regression: master builds none of these projects.

The commit that waits apart changes a recorded row that the plan says must not change (Finding 4). The specs miss 13 faults that would change what Ceedling does, 6 of them in how the isolated second form's `.d` file is recorded or an interface's extras are kept (Finding 5). The rest is comments, docs and thin rows.

| Area | Result |
| --- | --- |
| Code against the plan | Findings 1 to 4, 8. Every other sentence is done |
| `TestBuildExecutor` | All orders are in the table below. Findings 1, 2, 3 |
| Code left that compiles again | None found |
| Threads | Nothing new is shared |
| Staleness of generated headers | No fault in 12 edits. Finding 2 is about objects, not headers |
| Specs | Findings 5, 6, 7 |
| Messages | B1, B2 and both leads match the plan. Finding 8 on the fourth option |
| Comments, docs, commit messages | Findings 3, 9 |
| Ruby 3.0 | Nothing newer. Checked on Ruby 3.0.2 |
| Recordings | The branch changes only the rows allowed. f9c2c469 changes GEN-053 |

## Findings

### 1. After an isolated compile falls to the second form, a real inline function can answer for its mock

**Who reaches it.** A project with `:cmock ↳ :treat_inlines: :include`, whose test
- mocks two headers with inline functions, in different directories,
- includes a header that sits beside the first and includes it,
- tests a Partial whose own header sits beside the second and includes it, and
- needs the second form.

**What happens** (`x_iso_second_more`, at the end). The first compile fails. `near.h` is isolated from its `.d` file. The isolated first form fails too, and the isolated second form compiles. That form includes the real `src/hw2/b.h`, so its `#include "spi.h"` finds the real `spi.h` beside it. Nothing looks at what this last compile reached: `compile_test_file` returns from `add_isolated_dependencies` (`test_build_executor.rb`).

```
branch  build 1   1/2 pass   At line (10): "Expected 9 Was 1"
branch  build 2   1/2 pass   the same, with nothing changed: compiles b_impl, a_impl, mock_gpio, mock_spi, test_a_runner
branch  build 3   1/2 pass   the same, compiles nothing
master            unknown type name 'b_t'
```

Build 2 isolates `b.h` as well, from the longer `.d` file. That changes the search paths of every other object, but `test_a.c` itself counts as fresh. So it keeps the wrong object until something it reads changes.

Without `near.h` the same project (`x_iso_second_only`) passes 2/2, and its later builds compile nothing. There the first look finds nothing to isolate, so the second form's `.d` file is looked at.

**It breaks** "Where the second form could give a wrong answer, it stops the compile" and "not at all when nothing changed". A test whose real function happens to satisfy its assertion would pass on the real code. I infer that last point and did not run it.

### 2. A header that only the first form read is forgotten

**Who reaches it.** Any object that needs the second form, where a header read by the first form isn't read by the second. The second form includes a real header first, so a header with `#ifdef B_H … #else #include "net.h"` is enough. My project is made up for this, and I know of no real one.

**What happens** (`f_first_only`, at the end). `net.h` has a slip, so the first form fails and the second compiles without `net.h`. The second form's `.d` file then replaces the object's own. The next build corrects `net.h`:

```
branch  build 1   pass  1/1   compiles 6
branch  build 2   pass  1/1   compiles 0      <- net.h was corrected
branch  build 3   FAIL  0/1   compiles 6      <- the same files, after deleting build/: "Expected 6 Was 7"
master  build 2   FAIL  0/1
```

**It breaks** "an object's form follows from the files alone and not from earlier builds", which `PIPELINE.md:221` repeats. The isolated orders keep both lists (`add_isolated_dependencies` appends), so the two paths also disagree with each other.

### 3. One order reports the second form's error

**The order:** first form fails with nothing to isolate, second form compiles and reaches headers to isolate, isolated second form fails. The failure that stands is the last one.

**What it prints** (`y_iso_second_fails`: the project of Finding 1 without `near.h`, with `spi_get()` declared in `b.h` as well):

```
branch   src/hw2/b.h:4:19: error: static declaration of 'spi_get' follows non-static declaration
master   error: unknown type name 'b_t'
```

**It breaks** "If both fail, Ceedling reports the first form's error, as today". It may be the more useful error here, since the first form's was already overcome. If so, settle it and correct the texts. No example covers this order.

**Texts that this order makes untrue:**
- `PIPELINE.md:222`, "The first form's failure stands when both fail".
- `PIPELINE.md:218`, "One exception". This is a second one: the isolated compile is tried in the second form alone.
- `partials/README.md:170`, "Both forms then fail, and the developer sees the first form's error", as a general statement.
- `test_build_executor.rb:973`, "Only the first form's is left, beside the failure that stands". The `.d` file left is the second form's.
- `test_build_executor.rb:1034`, "The doctor sees the first attempt's .d file".
- `test_build_executor.rb:891`, "either way isolation is worked out once". It is worked out twice when the first look finds nothing and the second form compiles.
- `test_build_executor.rb:895`, "With headers to isolate, only the isolated compile does".
- Commit 4d6ce8a's message, "Where both fail, the first form's error is the one reported".

### 4. f9c2c469 changes a recording outside the allowed rows

`spec/contract/recorded/GEN-053.yml` changes one message line. It follows from the plan's own new first sentence, but the plan also says "No other recorded row changes", and only PART-001, 003, 004, 005 and 020 to 034 may differ. The row needs settling, not the code.

### 5. Faults that no example notices

I planted 177 faults in the branch, at least one in every changed method, and ran each against 1212 unit examples. The survivors then ran against the 11 contract rows nearest to them, and against all of `spec/units` with the Partials integration specs (8588 examples). Three in the executor also ran against the system specs for sibling headers and Partials rebuilds. Of 17 faults in f9c2c469, run against `spec/units/diagnostics`, 2 survived, and both only change how an odd guard line is read.

**These change what Ceedling does, and nothing noticed:**

| File | Fault | What it would do |
| --- | --- | --- |
| `partial_header_writer.rb` | `[flag, wanted].compact` → `[wanted \|\| flag].compact`. Also: only the first macro written, and no extras flag in the second form | The second form loses the interface's extras. **Proven:** a project that keeps an inline function of a mocked module passes 1/1 on the branch and, with the first fault, stops at `undefined reference to 'b_twice'` |
| `test_build_executor.rb` | `return add_isolated_dependencies(…) if isolated` → `return nil if isolated` | Headers that only the isolated second form read are never recorded |
| `test_build_executor.rb` | `add_isolated_dependencies` without `register_gcc_deps_file( lasting )` | They aren't registered in that build |
| `test_build_executor.rb` | The same without its `exist_with_retry?` check | A missing `.d` file would raise |
| `partials.rb` | `/\bstatic\b/` → `/static/` in `storage?` | A function that uses a name such as `static_cfg` stops the second form |
| `partializer.rb` | `_record_searched_header` takes `.last` for `.first` | Another header extension wins |
| `partializer.rb` | `_explain_other_header` ignores the extension | B1 compares two different headers |
| `partializer.rb` | `_directive` names MOCK for a module both tested and mocked | Contradicts its comment |
| `partializer.rb` | `_earlier_search_path` returns the path as configured | B1 prints another spelling |
| `partials_manager.rb` | `{ **split, test: nil }` → `split` | The include lists are logged twice |
| `generator_partials.rb` | `_forms` without `.uniq` | `#error` names a thing twice |

That is 13 faults, counting the three in the first row apart.

**Noticed only by a contract row, by no unit example:** the second form's lists worked out without the module's own types header (`remap_partial_includes`, noticed by PART-003, 004 and 005), `second:` not passed for the types header (`generator.rb`), `_includes_partial?` counting the module itself, `searched_header` returning a bare file name.

**Survivors I don't count:**
- `StringIO.new( ''.b )` with a plain string, and macros written again before each later type. Both look harmless.
- Code no caller reaches: the `kind` of `generate_partial_macro` (only `WANTED` is passed), and "This test" in `_test_subject` (its production caller always passes a path).

### 6. What the examples check

- **`two_forms_spec.rb:199`, "reads as one form or the other, whole".** The first form is compared with a header generated on its own, as the plan asks. The second form is compared with the text that `merge` was given. So a fault in *generating* the second form can't show here.
- **What the fuzz never makes:** a `closing` include, a header without a guard (types and `#error` groups), a macro invocation, an `extern`, or a header where only some functions are mocked. Every module name begins with `m`.
- **`file_wrapper_spec.rb:540`** works out its expected hash with the code it checks.
- **`generator_partials_spec.rb:618`, "in every header of a module with a clash in any",** checks the implementation header only.

### 7. Rows thinner than the plan asks

Every scenario the plan lists has a row. "A second build follows in each row that uses the second form: nothing compiles again. Then the cause goes away" is only partly there:

| Row | No-op build | Build after the cause goes away |
| --- | --- | --- |
| PART-003, 004, 005 | no | no |
| PART-021, 022, 033 | yes | no |
| PART-020 | yes | yes |
| PART-034 (`w_slip_then_fix`) | yes | yes, but **both** forms fail in its first build, so no object goes from the second form to the first |

No recording says which form compiled an object, so a fault that always used the second form would show only through its results.

### 8. Where the code and the plan or a message part

- **The fourth option in f9c2c469 is sometimes left out.** The plan only adds it. The code drops it where `WholeFileIncludeGuard` finds a guard, which is a second definition beside `extract_include_guard`. I compared them on small headers:
  - *Option missing, though Ceedling reads no guard:* a `#pragma` between `#ifndef` and `#define`. This is the case the option's own words, "#define on the next line", would solve.
  - *Option shown, though Ceedling reads the guard:* an `#include` before the guard or after its `#endif`, `extern "C"` around it, a spliced `#define`, a string holding `/*`. The comment there accepts a needless option.
- **`Partials.storage?` matches `static` inside a string.** With `const char *s = "static";` in a header's inline function, the second form stops and the project isn't fixed. Master fails too. The word in a comment does no harm.

### 9. Comments, docs and commit messages against the maintainer's rule

I found no issue number, plan label or bug named in a changed comment, title or doc. Beyond the untrue texts in Finding 3:

- **`test_build_executor_spec.rb:963-964`.** A new context was put between a comment and its own context. The comment, "The isolation directory takes a new name every build…", now stands over "in a test with Partials", where it isn't true.
- **f9c2c469, `failed_compile`.** Its comment says it names the file the compiler was given. For an isolated copy it names the original. The message is right.
- **`partials/README.md:187`** reads badly: "…no include guard Ceedling can read, uses `#pragma once` among them".
- **`partials/README.md`** calls the extras macro both "macro" and "flag" in one paragraph.
- **`partializer.rb:1180`** is one unwrapped line, about twice as long as its neighbours.
- **Commit messages that name a past state,** if the rule is read strictly: 584ee2f ("what Ceedling does today", "as they do today"), c497d6e ("has a new name", "no build defines it yet"), 4d6ce8a ("now gets a second try"), 0d95b50 ("builds as before"), f9c2c469 ("now name").

## Every order of attempts

I ran the real `TestBuildExecutor` and `CompilationRetryinator` with a scripted compiler that writes real `.d` files. **o** is the search paths as they stand, **i** is isolated, **1** and **2** are the forms. "Tracker" is what is registered in that build. The next build registers only the `.d` file on disk.

**A test's own file, no Partials**

| Attempts | Failure that stands | `.d` holds | Tracker |
| --- | --- | --- | --- |
| o1 ok, nothing to isolate | none | o1 | o1 |
| o1 fails, nothing to isolate | o1 | o1 | o1 |
| o1 ok, i1 ok | none | o1 | o1 |
| o1 ok, i1 fails | i1 | o1 | o1 |
| o1 fails, i1 ok | none | o1 | o1 |
| o1 fails, i1 fails | i1 | o1 | o1 |

**A test's own file, with Partials**

| Attempts | Failure that stands | `.d` holds | Tracker |
| --- | --- | --- | --- |
| *Nothing to isolate in either form* | | | |
| o1 ok | none | o1 | o1 |
| o1 fails, o2 ok | none | **o2** (Finding 2) | o1, o2 |
| o1 fails, o2 fails | o1 | o1 | o1 |
| *Headers to isolate seen by the first form* | | | |
| o1 ok, i1 ok | none | o1 | o1 |
| o1 ok, i1 fails, i2 ok | none (Finding 1) | o1, i2 | o1, i2 |
| o1 ok, i1 fails, i2 fails | i1 | o1 | o1 |
| o1 fails, i1 ok | none | o1 | o1 |
| o1 fails, i1 fails, i2 ok | none (Finding 1) | o1, i2 | o1, i2 |
| o1 fails, i1 fails, i2 fails | i1 | o1 | o1 |
| *Headers to isolate seen only by the second form* | | | |
| o1 ok | none | o1 | o1 |
| o1 fails, o2 ok, i2 ok | none | o2, i2 | o1, o2, i2 |
| o1 fails, o2 ok, i2 fails | **i2** (Finding 3) | o2 | o1, o2 |
| o1 fails, o2 fails | o1 | o1 | o1 |

Each isolated compile also leaves its own `.d.isolated_retry`, and `.d.isolated_retry.second_form` where i2 compiled. Nothing reads them later.

**Any other source.** "Isolated copy" is a source beside a mocked header with inline functions. It goes the same way, with i1 and i2 throughout.

| Attempts | Failure that stands | `.d` holds | Tracker |
| --- | --- | --- | --- |
| No Partials: o1 ok, or o1 fails | none, or o1 | o1 | o1 |
| Partials: o1 ok | none | o1 | o1 |
| Partials: o1 fails, o2 ok | none | **o2** (Finding 2) | o2 |
| Partials: o1 fails, o2 fails | o1 | o1 | o1 |

**Code left elsewhere.** Every C compile of a test goes through `CompilationRetryinator`, called in three places in `TestBuildExecutor`. The other callers of `generate_object_file_c` are the release build and the `bullseye`, `dependencies` and `gcov` plugins, which compile once.

## What I ran

All native, on Linux with GCC 13 as the test compiler, and GCC 14 for the Partials integration specs.

| Check | Result |
| --- | --- |
| `rspec spec/units` | 8271 examples, 0 failures |
| `rspec spec/integration` | 1167 examples, 0 failures, 15 pending |
| `rake specs:contract:parallel` | 2555 examples, 0 failures, 214 pending |
| Contract rows PART-0xx | 235 examples, 0 failures, 21 pending |
| `spec/units/diagnostics` at f9c2c469 | 240 examples, 0 failures |
| The branch merged with f9c2c469 (`git merge-tree`) | No conflict |
| Ruby 3.0.2, `ruby -c` on every changed `.rb` of both | All pass |
| Ruby 3.0.2, units of the changed Partials, executor, planner and file wrapper code | 1212 examples, 0 failures |
| Fuzz examples, 3 more seeds at 1500 runs each | Pass. The normal 250 runs take 0.48 s |
| 59 of the 235 trial projects (every 4th; 101 variants, 122 builds), master and branch | 49 pass on both, 55 fail on master and pass on the branch, 18 fail on both, **0 pass on master and fail on the branch** |
| First form's text against master's header, for those projects and 3 smaller runs | Equal, but for the extras macro's name |

**One oddity in the trials.** `two_names_one_module` names one module two ways. Master sometimes stops while preprocessing it, with "index 23635 out of string" (2 of 7 runs). The branch didn't in 7 runs. Two threads appear to preprocess the same file at once. The branch doesn't touch that code, so expect it there too. The project fails to build on both anyway.

**Staleness.** I made 12 edits, one at a time, and compared an incremental build's generated headers with a clean build's:
- A header only the compiler's search finds gains storage, gains a body, can't be read, or is removed.
- A mocked header gains a body, or its guard is renamed or removed.
- A mocked source, or a tested one, includes another Partial module.
- A module is tested instead of mocked, or is no longer a Partial, and that module's header gains storage.

All were equal, but for leftover files that nothing uses. A build with no change compiled nothing.

**Messages, as printed.** B1 and B2 match the plan's text, with the test's own macro. Following B1's advice makes the project pass. B1 is logged once for each cause, so a second test with the same cause isn't named. In f9c2c469 both leads open with `'<file>' did not compile.`

**Threads, by reading.** `log_once` and the header listings hold locks, `searched_filepath` is set for each test alone, and the retry code keeps nothing between calls.

## What I did not check

- The other 176 trial projects, and any trial with Clang or another GCC.
- macOS and Windows, including the derived Windows recordings.
- The full system specs. I ran only those for sibling headers and Partials rebuilds, and only with three planted faults.
- The surviving faults against the whole contract suite. They ran against 11 rows, so another row may notice one.
- The plugins' own compile calls beyond finding them.
- Threads under a race detector, or by any means but reading and the parallel suites.
- The plan's cost figures.
- A wrongly *passing* test under Finding 1, and a real project that has Finding 2.

## Projects that show Findings 1 to 3

Each runs with `trial/run.rb` from `origin/base/m4b-trials`.

**Finding 1, `x_iso_second_more.yml`**

```yaml
note: iso from first form, second form reaches another neighbour of a mocked header
project:
  cmock:
    treat_inlines: :include
  paths:
    include: [src/hw1, src/hw2, src/app]
steps:
- build: test:all
- build: test:all
- build: test:all
tree:
  src/hw1/gpio.h: |
    #ifndef GPIO_H
    #define GPIO_H
    static inline int gpio_read(int pin) { return pin; }
    #endif
  src/hw1/near.h: |
    #ifndef NEAR_H
    #define NEAR_H
    #include "gpio.h"
    #endif
  src/hw2/spi.h: |
    #ifndef SPI_H
    #define SPI_H
    static inline int spi_get(void) { return 1; }
    #endif
  src/hw2/b.h: |
    #ifndef B_H
    #define B_H
    #include "spi.h"
    typedef int b_t;
    int b_get(b_t x);
    #endif
  src/hw2/b.c: |
    #include "b.h"
    int b_get(b_t x) { return x; }
  src/app/a.h: |
    #ifndef A_H
    #define A_H
    #include "b.h"
    int a_run(b_t x);
    #endif
  src/app/a.c: |
    #include "a.h"
    int a_run(b_t x) { return x; }
  test/test_a.c: |
    #include "unity.h"
    #include "ceedling.h"
    #include "near.h"
    #include TEST_PARTIAL_PUBLIC_MODULE(a)
    #include TEST_PARTIAL_PUBLIC_MODULE(b)
    #include "mock_gpio.h"
    #include "mock_spi.h"
    void setUp(void) {}
    void tearDown(void) {}
    void test_spi(void) { spi_get_ExpectAndReturn(9); TEST_ASSERT_EQUAL(9, spi_get()); }
    void test_gpio(void) { gpio_read_ExpectAndReturn(3, 7); TEST_ASSERT_EQUAL(7, gpio_read(3)); }
```

**Finding 2, `f_first_only.yml`**

```yaml
note: net.h is read by the first form alone. Its slip goes away in the second build
project:
  paths:
    include: [src]
steps:
- build: test:all
- write:
    src/net.h: |
      typedef int net_t;
      #define B_RATE 2
  build: test:all
- rm: build
  build: test:all
tree:
  src/net.h: |
    typedef int net_t
    #define B_RATE 2
  src/a.h: |
    #ifndef A_H
    #define A_H
    int a_run(void);
    #endif
  src/helper.h: |
    #ifndef HELPER_H
    #define HELPER_H
    #ifdef B_H
    #define B_RATE 1
    #else
    #include "net.h"
    #endif
    #endif
  src/a.c: |
    #include "a.h"
    #include "b.h"
    #include "helper.h"
    int a_run(void) { return B_RATE + b_status(); }
  src/b.h: |
    #ifndef B_H
    #define B_H
    int b_status(void);
    #endif
  src/b.c: |
    #include "b.h"
    int b_status(void) { return 0; }
  test/test_a.c: |
    #include "unity.h"
    #include "ceedling.h"
    #include TEST_PARTIAL_PUBLIC_MODULE(a)
    #include MOCK_PARTIAL_PUBLIC_MODULE(b)
    void setUp(void) {}
    void tearDown(void) {}
    void test_run(void) { b_status_ExpectAndReturn(5); TEST_ASSERT_EQUAL(6, a_run()); }
```

**Finding 3, `y_iso_second_fails.yml`**

```yaml
note: iso from first form, second form reaches another neighbour of a mocked header
project:
  cmock:
    treat_inlines: :include
  paths:
    include: [src/hw1, src/hw2, src/app]
steps:
- build: test:all
tree:
  src/hw1/gpio.h: |
    #ifndef GPIO_H
    #define GPIO_H
    static inline int gpio_read(int pin) { return pin; }
    #endif
  src/hw2/spi.h: |
    #ifndef SPI_H
    #define SPI_H
    static inline int spi_get(void) { return 1; }
    #endif
  src/hw2/b.h: |
    #ifndef B_H
    #define B_H
    #include "spi.h"
    static inline int spi_get(void);
    typedef int b_t;
    int b_get(b_t x);
    #endif
  src/hw2/b.c: |
    #include "b.h"
    int b_get(b_t x) { return x; }
  src/app/a.h: |
    #ifndef A_H
    #define A_H
    #include "b.h"
    int a_run(b_t x);
    #endif
  src/app/a.c: |
    #include "a.h"
    int a_run(b_t x) { return x; }
  test/test_a.c: |
    #include "unity.h"
    #include "ceedling.h"
    #include TEST_PARTIAL_PUBLIC_MODULE(a)
    #include TEST_PARTIAL_PUBLIC_MODULE(b)
    #include "mock_gpio.h"
    #include "mock_spi.h"
    void setUp(void) {}
    void tearDown(void) {}
    void test_spi(void) { spi_get_ExpectAndReturn(9); TEST_ASSERT_EQUAL(9, spi_get()); }
    void test_gpio(void) { gpio_read_ExpectAndReturn(3, 7); TEST_ASSERT_EQUAL(7, gpio_read(3)); }
```
