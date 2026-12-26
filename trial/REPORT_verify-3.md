Status: complete

# Verify 3: the fixes after review 3

**Fixes 1, 2 and 3 cure what they were made for and break nothing I found. Fix 4 cures its own project, but it isn't ready: it still lets a test pass wrongly behind `#pragma once`, and it stops or breaks projects that `m4b-done-2` built rightly. Nothing that master builds stops on the branch, but for the one settled project.**

| Fix | Verdict | What it breaks, or leaves | Severity |
| --- | --- | --- | --- |
| 1. The isolated first form's `.d` list | **Cures** `d1_i1_only`: build 3 fails 0/1, as a clean build does | Breaks nothing found. The list is still dropped where the isolated first form *compiles*, as on master, and a delta build then passes wrongly | Low as a regression, since it's not new |
| 2. No advice for a directory named like a define | **Cures** it for `:defines`, for all tests or one, and for preprocessing | Breaks nothing found. A define given by `-D` in `:flags`, or by a header the test includes, still gets advice that fails | Low |
| 3. New examples | **Cures** the four asked for: both faults that change a build, and both in `_survives_macros?` | Nothing. The review's other five faults still go unnoticed | Low |
| 4. `WithheldInclude` | **Cures** `left_out_returns`, but not the same fault where the guard is misread | **A.** A test still passes wrongly | High in effect, plausible layout |
| | | **B.** The claimed "guard" empties a real macro. A test right on `m4b-done-2` reads -1 for 3 | High in effect, same layout |
| | | **C.** Harmless headers now stop the build, a `static const` table for one. 160 of my 432 projects | Medium |
| | | **D.** Two modules of one name with one guard name stop | Medium |

Master stops every project under A to D, so none of them breaks "Nothing that builds on master stops". B, C and D are projects that `m4b-done-2` built rightly. "Passes wrongly" below means that the test checks its own copy of the variable.

## Fix 4

### A. A test still passes wrongly where the guard is misread

`searched_header` takes the guard from `extract_module_include_guard`, which returns the first `#ifndef X` followed by `#define X`. In a header without a guard Ceedling can read, that can be a macro's default:

```c
#pragma once
#ifndef LED_MAX
#define LED_MAX 4
#endif
typedef int led_t;
static int led_count = 0;
```

`LED_MAX` passes for the guard, so the header isn't treated as unguarded, and claiming `LED_MAX` keeps nothing out:

```c
#ifdef LED_MAX
#error "The real header led.h can't be read beside this one"
#endif
#define LED_MAX
```

`fix.h` then brings in the real `led.h`, and the test resets its own `led_count`.

| Header opens with | Master | `m4b-done-2` | `m4b-done-3` |
| --- | --- | --- | --- |
| `#pragma once`, then the default (`wp_pragma`) | stops | passes wrongly | **passes wrongly 1/1** |
| No guard, the default first (`wp_none`) | stops | passes wrongly | **passes wrongly 1/1** |
| `#if !defined(LED_H)`, then the default (`wp_notdef`) | stops | passes wrongly | **passes wrongly 1/1** |
| `#pragma once`, no default (`wp_pragma_nomacro`) | stops | passes wrongly | stops |
| `#ifndef LED_H` (`wp_good`) | stops | passes wrongly | stops |

GCC 14 and clang give the same for `wp_pragma`. With the test comparing `&led_count` to the module's own, the first three rows fail 0/1 on `m4b-done-3`, which shows the two copies. It happens where the module's Partial comes before the header that brings the real one in. With the real header first, the `#error` works.

The comment "Without a guard nothing tells or prevents either, so the compile always stops" (`withheld_include.rb`) and the README's "claims the real header's guard so that none can later" don't hold here.

### B. The claim empties a real macro

In the same layout, `#define LED_MAX` leaves the macro defined as nothing. The real header's default is then skipped. With `#define LED_LAST (LED_MAX - 1)`, `LED_LAST` becomes `( - 1)`, and it compiles.

| `cmdline_default` | Master | `m4b-done-2` | `m4b-done-3` |
| --- | --- | --- | --- |
| Test expects `LED_LAST` to be 3 | stops | passes 2/2 | **fails 1/2** |

GCC 13, GCC 14 and clang agree. All three misread openings do it. If the project defines `LED_MAX=8` itself, `#ifdef LED_MAX` always holds and `m4b-done-3` stops, where `m4b-done-2` passes and reads 7.

### C. Harmless headers now stop the build

`m4b-done-2` left the real header out of its own module's generated headers, and another module could still bring it in. `m4b-done-3` stops there, or claims the guard, and then nothing supplies the header's types: its module was read without it. An ordinary Partial's types header supplies them.

The smallest case is `min_const`. `led.h` holds `led_t` and `static const char led_names[2][4]`. `fix.h` includes it for `led_t`, and the test takes both modules as Partials. The test never reads the table.

```
min_const   master  stops
min_const   d2      pass  1/1
min_const   d3      FAIL  ceedling_partial_fix_impl.h:4:1: error: unknown type name 'fix_t'
```

432 projects, from six kinds of header, `led` tested, mocked or both, `fix` tested, mocked or plain, both orders, `led.c` including `fix.h` or not, with and without an unrelated need for the second form:

| Result | Projects |
| --- | --- |
| Pass on `m4b-done-2` and `m4b-done-3` | 272 |
| Pass on `m4b-done-2`, **stop on `m4b-done-3`**, stop on master | **160** |

Every test in them compares values that only the right build gives, and none reads the header's variable. The 160 are all headers with a `static` variable, a `static const` table, or an inline function where `led` is mocked. Headers with only types, `extern` variables, `_Static_assert` or an `extern "C"` block all pass.

Others that `m4b-done-2` passes and `m4b-done-3` stops:

- `extern_macro`: `#define EXTERN extern`, then `EXTERN int led_count;`. It gives no storage at all, but the raw text is read as a definition.
- `const_macro_alt`: `static const int LED_MAX = 4;`, and the test reads 4 from it.
- `mock_inline`: a mocked module whose header also holds an inline helper that nothing calls. The mock answers rightly on `m4b-done-2`.
- `led_uses_type`: the module's own functions take `led_t`.
- `gcov_held`, and `inl_held` and `inl_mock` with `:treat_inlines: :include`.
- `two_apart_first` and `two_cross_first`: two withheld modules after the header that reaches both. With it last, they pass.
- `before_*_trg` and `after_*_trg`: a plain header brings the real one in, before or after the Partial.

Whether to accept C is a judgment for the lead. A stop is safer than a wrong pass, but an ordinary Partial with the same files passes on the branch (`ord_const`), since its types header supplies `led_t`. And `static const` data can't be changed by the module, so a copy differs only in its address, and `EXTERN` gives no storage.

### D. Two modules of one name that share a guard name

`src/led.h` is withheld, `lib/led.h` is an ordinary Partial's header, and both use `LED_H`. By reading, the withheld one claims `LED_H`, so the other's types count as already there.

| `samename_*` | Master | `m4b-done-2` | `m4b-done-3` |
| --- | --- | --- | --- |
| Both `LED_H`, either order | stops | passes 2/2 | **stops** |
| `LED_H` and `LIB_LED_H`, either order | stops | passes 2/2 | passes 2/2 |

### What held

- **Delta builds.** A header that gains or loses its variable, or has its guard renamed or removed, gives the same result in the next build as in a clean one. The two guard cases stop before and after, so they show little.
- **Never reached.** A withheld header nothing else brings in: passes in either form, tested or mocked, under all four preprocessor settings.
- **An unguarded header** with a variable, and no default to misread, always stops the second form. That is the settled rule. `m4b-done-2` passes the eight such builds I made.

## Fix 1

| Project | Master | `m4b-done-2` | `m4b-done-3` |
| --- | --- | --- | --- |
| `net.h` corrected (`i1_fixed`) | fails rightly | **passes wrongly**, then a clean build fails | fails 0/1, as a clean build does |
| The slip one header further (`i1_deep`) | fails rightly | passes wrongly | fails rightly |
| With `gcov` (`i1_gcov`) | fails rightly | passes wrongly | fails rightly |
| `net.h` touched, then nothing changed | stops | compiles 2, then 0 | compiles 3, then 0 |

`i1_fixed` gives the same with GCC 14 and clang. An unchanged build compiles nothing in any of them.

**What it leaves, 1: the isolated first form compiles.** Its list is still dropped, so the object's `.d` file doesn't name `net.h`. In `ok_1_to_2`, the finding's own project with a sound `net.h`, `RATE` goes from 1 to 2 in build 2. The test expects 1.

| | b1 | b2, `RATE` is 2 | b3, clean |
| --- | --- | --- | --- |
| Master | pass | **pass**, compiles 2, not the test file | fails 0/1 |
| `m4b-done-2` and `m4b-done-3` | pass | **pass**, compiles 2, not the test file | fails 0/1 |

Master passes wrongly too, so this is an older fault and not one of the branch's. But the new sentence in `PIPELINE.md`, "The object's `.d` file then names what every form read", isn't true of this order, and the example "adds nothing where the isolated headers compile in their first form" pins the omission. In `good_to_slip`, where `net.h` gains a slip, the branch gives 0/1 in a delta build and 1/1 in a clean one. Master stops in both.

**What it leaves, 2: a missing header (`i1_deleted`).** `net.h` is deleted, a build runs, and `net.h` comes back corrected. Build 4 compiles 0 and passes, and a clean build fails 0/1. The likely cause, which I didn't trace, is that no compile names a header it can't find. `m4b-done-2` does the same. Master stops while the header is missing and then fails rightly, so this wrong pass is the branch's own, in a very rare layout.

## Fix 2

I built each project, then followed the notice's words, or the same directive where it gave none.

| How `nrf52` is defined, for `hal/nrf52/drivers/` | Advice on `m4b-done-2` | Advice on `m4b-done-3` | The directive works |
| --- | --- | --- | --- |
| `:defines` for all tests, or for this test | yes | none | no |
| `:defines` `:preprocess` only | yes | none | no |
| Part of a longer directory name, `v2.nrf52-a` | yes | none | no |
| Not at all, or for another test only | yes | yes | yes |
| `-Dnrf52` in `:flags` | yes | **yes** | **no** |
| `#define nrf52 1` in a header the test includes | yes | **yes** | **no** |
| `nrf52=nrf52` | yes | none | yes. The loss is nothing |

The review's own `b1_0_STM32F407xx` gives no advice any more. `STM32F407xx` without a define still gets it, and it works.

## Fix 3

Each fault was planted alone in `m4b-done-3` and run against the Partials, generator, executor and planner units (1143 examples).

| Fault | Now |
| --- | --- |
| A held macro takes the condition of the type after it | caught |
| `PartialHeaderWriter#function` without `_stand_under( nil )` | caught |
| `_survives_macros?` without `unix`, and without a leading underscore | both caught |
| `add_dependencies` with `exist?` | not noticed |
| `static_inside?` joins what stands around a comment | not noticed |
| `write_types`, last call: held macros written plainly | not noticed |
| `settle_dependencies` adds a list whichever form compiled | not noticed |
| `add_dependencies` without `restore_isolated_dependencies` | not noticed |

The review found no effect on a build for the last five. I also planted 16 faults in the code of fixes 1, 2 and 4, and all 16 are caught. No example covers a misread guard.

## What I ran

| Check | Result |
| --- | --- |
| The 235 trial projects, 478 variants, master and `m4b-done-3`, GCC 13 | 317 the same, 159 fixed, 2 stop: the settled `t_link_by_name` and `w_link_option` (`as_is`) |
| 544 new projects on `m4b-done-2` and `m4b-done-3`, GCC 13 | As above. 42 more of a first draft, most of which stop on every checkout, aren't counted |
| Master | Each of the 432 and of the 49 in the second set that `m4b-done-3` doesn't pass, and all of the smaller sets but fix 2's |
| 8 projects with GCC 14 and clang | The same as GCC 13 |
| `spec/integration/partial*_spec.rb` with `gcc-14` | 273 examples, 0 failures, 3 pending |
| Contract rows `PART-0xx` | 235 examples, 0 failures, 21 pending |
| Partials, generator, executor and planner units | 1143 examples, 0 failures |

One run was thrown away and repeated whole: half of the 432 projects, after I damaged `/dev/null` in my container while they built. The trial run was paused then. Its totals equal review 3's.

## Not checked

- The full unit, contract, integration and system suites.
- Windows, macOS, Bullseye and response files.
- The 235 trial projects on `m4b-done-2`, or with GCC 14 or clang.
- Whether B can make a test pass wrongly. I only saw it fail one that was right.
- Fix 2 on master, which has no such notice.
- How often real projects have a header that only the compiler's search finds. Mine were made for the purpose.

## Projects

Each runs with `trial/run.rb` from `origin/base/m4b-trials`. The rest differ from these by the lines named above.

**`wp_pragma.yml`**

```yaml
---
note: wp_pragma
tree:
  src/led.h: |
    #pragma once
    #ifndef LED_MAX
    #define LED_MAX 4
    #endif
    typedef int led_t;
    static int led_count = 0;
    int led_push(void);
    void *led_addr(void);
  src/led.c: |
    #include "src/led.h"
    #include "src/hal/fix.h"
    int led_push(void) { return ++led_count; }
    void *led_addr(void) { return &led_count; }
  src/hal/fix.h: |
    #ifndef FIX_H
    #define FIX_H
    #include "src/led.h"
    typedef led_t fix_t;
    fix_t fix_get(void);
    #endif
  src/hal/fix.c: |
    #include "src/hal/fix.h"
    fix_t fix_get(void) { return 5; }
  test/test_led.c: |
    #include "unity.h"
    #include "ceedling.h"
    #include TEST_PARTIAL_ALL_MODULE_AT(src, led)
    #include TEST_PARTIAL_ALL_MODULE_AT(src/hal, fix)
    void setUp(void) {}
    void tearDown(void) {}
    void test_reset(void) { led_push(); led_count = 0; TEST_ASSERT_EQUAL(0, led_count); }
project:
  paths:
    include:
    - "."
    source:
    - src/**
```

**`cmdline_default.yml`**

```yaml
---
note: cmdline_default
tree:
  src/led.h: |
    #ifndef LED_MAX
    #define LED_MAX 4
    #endif
    #define LED_LAST (LED_MAX - 1)
    typedef int led_t;
    static int led_count = 0;
    int led_push(void);
  src/led.c: |
    #include "src/led.h"
    int led_push(void) { return 3; }
  src/hal/fix.h: |
    #ifndef FIX_H
    #define FIX_H
    #include "src/led.h"
    typedef led_t fix_t;
    fix_t fix_get(void);
    #endif
  src/hal/fix.c: |
    #include "src/hal/fix.h"
    fix_t fix_get(void) { return 5; }
  test/test_led.c: |
    #include "unity.h"
    #include "ceedling.h"
    #include TEST_PARTIAL_ALL_MODULE_AT(src, led)
    #include TEST_PARTIAL_ALL_MODULE_AT(src/hal, fix)
    void setUp(void) {}
    void tearDown(void) {}
    void test_a(void) { fix_t a = 5; TEST_ASSERT_EQUAL(a, fix_get()); TEST_ASSERT_EQUAL(3, led_push()); }
    void test_l(void) { TEST_ASSERT_EQUAL(3, LED_LAST); }
project:
  paths:
    include:
    - "."
    source:
    - src/**
```

**`min_const.yml`**

```yaml
---
note: min_const
tree:
  src/led.h: |
    #ifndef LED_H
    #define LED_H
    typedef int led_t;
    static const char led_names[2][4] = { "on", "off" };
    int led_push(void);
    #endif
  src/led.c: |
    #include "src/led.h"
    int led_push(void) { return 3; }
  src/hal/fix.h: |
    #ifndef FIX_H
    #define FIX_H
    #include "src/led.h"
    typedef led_t fix_t;
    fix_t fix_get(void);
    #endif
  src/hal/fix.c: |
    #include "src/hal/fix.h"
    fix_t fix_get(void) { return 5; }
  test/test_led.c: |
    #include "unity.h"
    #include "ceedling.h"
    #include TEST_PARTIAL_ALL_MODULE_AT(src, led)
    #include TEST_PARTIAL_ALL_MODULE_AT(src/hal, fix)
    void setUp(void) {}
    void tearDown(void) {}
    void test_a(void) { fix_t a = 5; TEST_ASSERT_EQUAL(a, fix_get()); TEST_ASSERT_EQUAL(3, led_push()); }
project:
  paths:
    include:
    - "."
    source:
    - src/**
```

**`samename_same_srcfirst.yml`**

```yaml
---
note: samename_same_srcfirst
tree:
  src/led.h: |
    #ifndef LED_H
    #define LED_H
    typedef int led_t;
    static int led_count = 0;
    int led_push(void);
    #endif
  src/led.c: |
    #include "src/led.h"
    int led_push(void) { return 3; }
  lib/led.h: |
    #ifndef LED_H
    #define LED_H
    typedef struct { int b; } lib_led_t;
    int lib_led_get(lib_led_t *p);
    #endif
  lib/led.c: |
    #include "lib/led.h"
    int lib_led_get(lib_led_t *p) { return p->b; }
  test/test_led.c: |
    #include "unity.h"
    #include "ceedling.h"
    #include "src/use.h"
    #include TEST_PARTIAL_ALL_MODULE_AT(trg, trg)
    #include TEST_PARTIAL_ALL_MODULE_AT(src, led)
    #include TEST_PARTIAL_ALL_MODULE_AT(lib, led)
    void setUp(void) {}
    void tearDown(void) {}
    void test_a(void) { lib_led_t l = { 4 }; TEST_ASSERT_EQUAL(4, lib_led_get(&l)); TEST_ASSERT_EQUAL(3, led_push()); }
    void test_t(void) { TEST_ASSERT_EQUAL(6, trg_up(5)); }
  src/use.h: |
    #ifndef USE_H
    #define USE_H
    #include "trg.h"
    #endif
  trg/trg.h: |
    #ifndef TRG_H
    #define TRG_H
    typedef struct { int q; } trg_s;
    typedef int trg_t;
    int trg_up(trg_t v);
    #endif
  trg/trg.c: |
    #include "trg.h"
    int trg_up(trg_t v) { return v + 1; }
project:
  paths:
    include:
    - "."
    - trg
    - lib
    source:
    - src/**
    - trg
    - lib
```

**`mock_inline.yml`**

```yaml
---
note: mock_inline
tree:
  src/led.h: |
    #ifndef LED_H
    #define LED_H
    typedef int led_t;
    static inline int led_half(int v) { return v / 2; }
    int led_push(void);
    #endif
  src/led.c: |
    #include "src/hal/fix.h"
    #include "src/led.h"
    int led_push(void) { return 3; }
  src/hal/fix.h: |
    #ifndef FIX_H
    #define FIX_H
    #include "src/led.h"
    typedef led_t fix_t;
    fix_t fix_get(void);
    #endif
  src/hal/fix.c: |
    #include "src/hal/fix.h"
    fix_t fix_get(void) { return led_push(); }
  test/test_led.c: |
    #include "unity.h"
    #include "ceedling.h"
    #include MOCK_PARTIAL_PUBLIC_MODULE_AT(src, led)
    #include TEST_PARTIAL_ALL_MODULE_AT(src/hal, fix)
    void setUp(void) {}
    void tearDown(void) {}
    void test_a(void) { led_push_ExpectAndReturn(9); TEST_ASSERT_EQUAL(9, fix_get()); }
project:
  paths:
    include:
    - "."
    source:
    - src/**
```

**`i1_deleted.yml`**

```yaml
---
note: i1_deleted
tree:
  src/hw/s.h: |
    #ifndef S_H
    #define S_H
    static inline int s_get(void) { return 1; }
    #endif
  src/hw/n.h: |
    #ifndef N_H
    #define N_H
    #include "s.h"
    #include "port.h"
    #endif
  src/hw/port.h: |
    #ifndef PORTS_H
    #define PORTS_H
    #define PORT_S 1
    #endif
  src/cfg/port.h: |
    #ifndef PORT_H
    #define PORT_H
    #ifdef B_REAL
    #define RATE 1
    #else
    #include "net.h"
    #endif
    #endif
  src/cfg/net.h: |
    typedef int b_t
    #define RATE 2
  src/app/b.h: |
    #ifndef B_H
    #define B_H
    #define B_REAL 1
    typedef int b_t;
    int b_get(b_t x);
    #endif
  src/app/b.c: |
    #include "b.h"
    int b_get(b_t x) { return x; }
  src/app/a.h: |
    #ifndef A_H
    #define A_H
    #include "b.h"
    #include "n.h"
    int a_run(b_t x);
    #endif
  src/app/a.c: |
    #include "a.h"
    int a_run(b_t x) { return x; }
  test/test_b.c: |
    #include "unity.h"
    #include "ceedling.h"
    #include TEST_PARTIAL_PUBLIC_MODULE(a)
    #include TEST_PARTIAL_PUBLIC_MODULE(b)
    #include "mock_s.h"
    void setUp(void) {}
    void tearDown(void) {}
    #ifndef RATE
    #define RATE 0
    #endif
    void test_r(void) { TEST_ASSERT_EQUAL(1, RATE); }
project:
  cmock:
    treat_inlines: ":include"
  paths:
    include:
    - src/cfg
    - src/hw
    - src/app
steps:
- build: test:all
- rm: src/cfg/net.h
  build: test:all
- build: test:all
- write:
    src/cfg/net.h: |
      typedef int b_t;
      #define RATE 2
  build: test:all
- rm: build
  build: test:all
```

**`ok_1_to_2.yml`**

```yaml
---
note: ok_1_to_2
tree:
  src/hw/s.h: |
    #ifndef S_H
    #define S_H
    static inline int s_get(void) { return 1; }
    #endif
  src/hw/n.h: |
    #ifndef N_H
    #define N_H
    #include "s.h"
    #include "port.h"
    #endif
  src/hw/port.h: |
    #ifndef PORTS_H
    #define PORTS_H
    #define PORT_S 1
    #endif
  src/cfg/port.h: |
    #ifndef PORT_H
    #define PORT_H
    #ifdef B_REAL
    #define RATE 1
    #else
    #include "net.h"
    #endif
    #endif
  src/cfg/net.h: |
    typedef int b_t;
    #define RATE 1
  src/app/b.h: |
    #ifndef B_H
    #define B_H
    #define B_REAL 1
    typedef int b_t;
    int b_get(b_t x);
    #endif
  src/app/b.c: |
    #include "b.h"
    int b_get(b_t x) { return x; }
  src/app/a.h: |
    #ifndef A_H
    #define A_H
    #include "b.h"
    #include "n.h"
    int a_run(b_t x);
    #endif
  src/app/a.c: |
    #include "a.h"
    int a_run(b_t x) { return x; }
  test/test_b.c: |
    #include "unity.h"
    #include "ceedling.h"
    #include TEST_PARTIAL_PUBLIC_MODULE(a)
    #include TEST_PARTIAL_PUBLIC_MODULE(b)
    #include "mock_s.h"
    void setUp(void) {}
    void tearDown(void) {}
    #ifndef RATE
    #define RATE 0
    #endif
    void test_r(void) { TEST_ASSERT_EQUAL(1, RATE); }
project:
  cmock:
    treat_inlines: ":include"
  paths:
    include:
    - src/cfg
    - src/hw
    - src/app
steps:
- build: test:all
- write:
    src/cfg/net.h: |
      typedef int b_t;
      #define RATE 2
  build: test:all
- rm: build
  build: test:all
```

