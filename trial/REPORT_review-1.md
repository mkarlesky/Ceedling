Status: complete

# Review 1: projects the branch breaks, and tests that pass wrongly

## Verdict

**Not ready.** I found one new project that stops, and seven ways to a wrong answer.

| # | Finding | Kind | Proven |
| --- | --- | --- | --- |
| 1 | After a typo in a header is made and fixed, the test's old object stays. The test then passes, or fails, on values that are gone | **Wrong pass**, delta build | GCC 13 and 14, not clang |
| 2 | `gcov:all` now compiles another file as a Partial's original, and stops | **Stops**, builds on master | GCC 13 |
| 3 | A header that keeps a variable only under a setting: the test reads a copy | **Wrong pass** | GCC 13, 14, clang |
| 4 | A `static` local that a macro spells: the test runs a second copy of the function | **Wrong pass** | GCC 13, 14, clang |
| 5 | A header that holds a function's body only under a setting: the real one runs in place of the mock | **Wrong pass** | GCC 13, 14, clang |
| 6 | `#ifndef X` / `#define X 4`: the generated header puts the default back over the board's value | **Wrong pass** | GCC 13, 14, clang |
| 7 | `#pragma pack`: the test and the module have two sizes of one struct, with no setting involved | **Wrong pass** | GCC 13, 14, clang |
| 8 | An inline of a header that counts in another header's `static` | **Wrong pass** | GCC 13 |
| 9 | A typo in a header only the second form reads is never shown | Message | GCC 13 |
| 10 | Advice that fails when followed: B1, B2, and the guard option | Message | GCC 13 |
| 11 | "Multiple files matched … but chose" names a file that isn't used | Message | GCC 13 |

Findings 3, 5 and 6 share one cause. Ceedling reads a module's header alone, with the settings of the command line. In the second form the compiler reads the same header after another one has set something. The `#error` checks and the generated macros come from the first reading, so they can't see what the second one holds. The plan's "two sizes" entry covers a struct only.

Findings 3 to 8 don't build on master. No test that passes there gives another answer on the branch.

## 1. A stale object after a typo

The first form's `.d` file doesn't name a header that only the second form reads. When both forms fail, that `.d` file stays as the object's record. GCC leaves the object of the build before in place. The next build then sees nothing changed, and skips the compile.

It needs a header only the second form reads. I found two such layouts: a module header that only the compiler's search finds (#1459), and headers to isolate under `:treat_inlines: :include`.

`:paths` ↳ `:include` is `['.']`, and the rest is the runner's base project.

```c
/* src/drivers/uart_cfg.h */  #ifndef UART_CFG_H
                              #define UART_CFG_H
                              #define UART_MAX 4
                              #endif
/* src/drivers/uart.h */      #ifndef UART_H
                              #define UART_H
                              #include "uart_cfg.h"
                              typedef struct { int v; } uart_t;
                              int uart_put(uart_t *u);
                              #endif
/* src/drivers/uart.c */      #include "uart.h"
                              int uart_put(uart_t *u) { return u->v + UART_MAX; }
/* test/test_uart.c */        #include "unity.h"
                              #include "ceedling.h"
                              #include TEST_PARTIAL_PUBLIC_MODULE_AT(src/drivers, uart)
                              void setUp(void) {}
                              void tearDown(void) {}
                              void test_max(void) { TEST_ASSERT_EQUAL(4, UART_MAX); }
```

| Step | Delta build | Clean build of the same files |
| --- | --- | --- |
| 1. Build | exit 0, 1 of 1 passes | the same |
| 2. `UART_MAX` 8, and a line `typo here;` below it | exit 1, no compile | the same |
| 3. Take the typo away, keep 8 | **exit 0, 1 of 1 passes** | exit 1, `Expected 4 Was 8` |
| 4. Build again | **exit 0, 1 of 1 passes** | exit 1 |

Step 3 logs `Skipping compilation for 1 object (nothing changed)`, and the object keeps its time from step 1. The clean build's `test_uart.d` names `uart.h` and `uart_cfg.h`, and the delta build's names neither.

- **The other way round,** with `TEST_ASSERT_EQUAL(1 + UART_MAX, uart_put(&u))` for `u = { 1 }`, a right test fails with `Expected 5 Was 9` until something else touches it.
- **With headers to isolate,** a typo made and fixed in `cfg.h` leaves the isolation out of the next builds. The Partial then runs the real inline in place of the mock: `Expected 0 Was 1`, and a clean build passes. Touching the test file repairs it. The project is `app.h`→`cfg.h`→`led.h`, with `app` and `cfg` tested and `led.h`'s inline mocked by `mock_led.h`. `app.h` uses a type of `cfg.h`.
- **A build killed between the two compiles** does the same to that project.
- **Control:** the same project with no type of `cfg.h` in `app.h` builds on master. The same typo leaves it right on both checkouts.
- **clang** removes the object when it fails, so its next build is right.

## 2. `gcov:all` stops

`:source` is `[lib/**, src/**]`, `:include` is `[src/**]`, and `gcov` is enabled.

```c
/* lib/drivers/uart.c */  int uart_sim_ready(void) { return 1; }
/* src/drivers/uart.h */  #ifndef UART_H
                          #define UART_H
                          typedef struct { int v; } uart_t;
                          int uart_put(uart_t *u);
                          void uart_wfi(void);
                          #endif
/* src/drivers/uart.c */  #include "uart.h"
                          int uart_put(uart_t *u) { return u->v; }
                          void uart_wfi(void) { __asm__ volatile ("wfi_on_cortex_m r0"); }
/* test/test_uart.c */    #include "unity.h"
                          #include "ceedling.h"
                          #include TEST_PARTIAL_MODULE_AT(src/drivers, uart)
                          TEST_PARTIAL_CONFIG_AT(src/drivers, uart, uart_put)
                          void setUp(void) {}
                          void tearDown(void) {}
                          void test_put(void) { uart_t u = { 3 }; TEST_ASSERT_EQUAL(3, uart_put(&u)); }
```

| | `test:all` | `gcov:all` |
| --- | --- | --- |
| Master | passes | passes. It compiles `lib/drivers/uart.c` as the original |
| Branch | passes | `src/drivers/uart.c:3: Error: no such instruction: 'wfi_on_cortex_m r0'` |

The branch picks the right file, and master measured the wrong one. But the project stops, and it isn't `t_link_by_name`: nothing is linked from `lib/`, and no symbol is missing. The Partial leaves `uart_wfi()` out so the host never sees it. The original holds it.

## 3 to 8. The second form answers wrongly

Each project stops on master with a type defined twice, and passes on the branch. The runner's base project is used, plus what is named. Each header has a plain `#ifndef` guard, left out here. `PROOF` lines are what the test printed.

**3. A variable under a setting.** `test_log.c` includes `app.h`, then `TEST_PARTIAL_ALL_MODULE(log)`.

```c
/* log.h */  typedef struct { int v; } log_op_t;
             #ifdef LOG_LOCAL
             static int log_count = 3;
             #else
             extern int log_count;
             #endif
             int log_level(void);
/* log.c */  #include "log.h"
             int log_count = 3;
             int log_level(void) { log_count++; return log_count; }
/* app.h */  #define LOG_LOCAL
             #include "log.h"
             int app_take(log_op_t op);
/* test */   log_level(); TEST_ASSERT_EQUAL(3, log_count);   /* passes. The module's is 4 */
```
```
PROOF test &log_count=0x55b55dcac010 value 3, module &log_count=0x55b55dcac014 value 4
```
The same passes where one `all.h` includes `cfg.h`, which sets the macro, and then the module's header.

**4. A hidden `static` local.** `Partials.storage?` looks for the word `static` in the unexpanded body. With `static` written out, the compile stops, as designed. The test includes `app.h`, which includes `log.h`, then `TEST_PARTIAL_ALL_MODULE(log)`.

```c
/* port.h */ #define KEEP static
/* log.h */  #include "port.h"
             typedef struct { int v; } log_op_t;
             static inline int log_next(void) { KEEP int n; return ++n; }
             int log_level(void);
/* log.c */  #include "log.h"
             int log_level(void) { return log_next(); }
/* test */   log_level(); log_level(); TEST_ASSERT_EQUAL(1, log_next());   /* passes. It should be 3 */
```
```
PROOF log_level() gave 1 2, then log_next() gave 1. test log_next=0x55fee6eea1c9, module log_next=0x55fee6eea27a
```

**5. The real function for the mock.** `test_a.c` has `TEST_PARTIAL_PUBLIC_MODULE(a)` and `MOCK_PARTIAL_PUBLIC_MODULE(b)`, with CMock's `:ignore`.

```c
/* b.h */     typedef enum { B_OK, B_FAIL } b_status_E;
              #ifdef B_FAST
              static inline int b_read(void) { return 7; }
              #else
              int b_read(void);
              #endif
/* board.h */ #define B_FAST
              #include "b.h"
              b_status_E board_ok(void);
/* a.h */     int a_run(void);
/* a.c */     #include "a.h"
              #include "board.h"
              #include "b.h"
              int a_run(void) { return b_read() > 5 ? 1 : 0; }
/* test */    b_read_IgnoreAndReturn(9); TEST_ASSERT_EQUAL(1, a_run());   /* passes on 7, not 9 */
```
```
PROOF a.c: b_read() gave 7
```
With `b_read_IgnoreAndReturn(2)` and an expected 0, the test fails: `Expected 0 Was 1`.

**6. A macro's other value.** Same directives as 5. The generated types header writes `#define B_LEN 4` below the real header. The compiler only warns, and the console doesn't show it.

```c
/* b.h */     #ifndef B_LEN
              #define B_LEN 4
              #endif
              typedef struct { unsigned char buf[B_LEN]; } b_t;
              int b_send(b_t *b);
/* board.h */ #define B_LEN 16
              #include "b.h"
/* a.h */     int a_len(void);
/* a.c */     #include "a.h"
              #include "board.h"
              #include "b.h"
              int a_len(void) { return B_LEN; }
/* test */    TEST_ASSERT_EQUAL(4, a_len());   /* passes. The product gives 16 */
```
```
PROOF a.c: B_LEN 4, sizeof b.buf 16
```
Here one file holds both values at once. A loop to `B_LEN` fills a quarter of the buffer.

**7. A packed struct.** The Partial drops `#pragma pack`, as on master. Master then uses the unpacked struct in the test and the module alike. The second form gives the test the packed one. The test includes `app.h`, which includes `b.h`, then `TEST_PARTIAL_PUBLIC_MODULE(b)`.

```c
/* b.h */  #pragma pack(push, 1)
           typedef struct { char id; int value; } b_t;
           #pragma pack(pop)
           int b_get(b_t *b);
/* b.c */  #include "b.h"
           int b_get(b_t *b) { return b->value; }
/* test */ struct { b_t b; char after[16]; } s = { { 1, 9 }, { 0 } }; TEST_ASSERT_EQUAL(0, b_get(&s.b));   /* passes. 9 was stored */
```
```
PROOF test sizeof(b_t)=5, module sizeof(b_t)=8, value written 9, read 0
```
lwIP's idiom, an `#include "pack_begin.h"` and `"pack_end.h"` around the struct, gives two sizes as well.

**8. State in another header.** As 4, but the body is `return ++log_n;` and `log.h` includes `log_state.h`, which holds `static int log_n;`. The test passes with `log_next()` at 1 after two calls of `log_level()`. Without `app.h` in the test, both checkouts fail it, rightly.

## 9. The developer's mistake isn't shown

In step 2 of finding 1, the console says:

```
ceedling_partial_uart_impl.h:4:14: error: unknown type name 'uart_t'
test/test_uart.c:6:23: error: unknown type name 'uart_t'
```

Neither `uart_cfg.h` nor `typo` appears at verbosity 3 or 4. Only 5 (debug) shows it. On master the project never built, so nobody has met this message with a project that worked a minute ago. A mistake in the test or in a source is shown, but below the first form's own errors, such as a type defined twice, which nobody has to fix.

## 10. Advice followed word for word

**B1, over 21 directory names.** The compiler reads `hal/<name>/drivers/sensor.h`. I wrote the directory the notice gives into the directive, added `.`, and built again.

| Result | Names |
| --- | --- |
| Passes | `v2`, `stm32-f4`, `2024.1`, `1e-3`, `c++`, `@v2`, `v2..x`, `v2(old)`, `i386`, `x86_64`, and `v2` with `:use_test_preprocessor: :none` |
| **Fails** | **`STM32F4` with `STM32F4` in `:defines`**, `linux`, `unix`, `stm32 f4` (a space), `$v2`, `v#2`, `a,b`, `o'brien`, `__FILE__`, `é` |

The directive's macro expands its directory, so a name that is also a symbol becomes `1`. A directory named for the chip, beside a define of the same name, is common. The build then says `unknown type name 'sensor_t'`. `é` stops with `incompatible character encodings`, which master does too.

**B2, option 2 names `:include` alone.** The module lies in `hw/drivers/`, and `:source` is `[src/**]`.

| Followed | Result |
| --- | --- |
| `hw` added to `:include`, header and source there | `undefined reference to 'sensor_read'` |
| `hw` added to `:include`, a source and no header | The same B2 message again |
| `hw` in `:include` and `hw/**` in `:source` | Passes |

**The guard option (f9c2c469 on top of the branch).** The option is offered for a header it can't help.

| Header | Option offered | After the guard is added |
| --- | --- | --- |
| `#pragma once`, a type, `static int log_count`, tested module, real header first | yes | Still fails, with the same error, and the option is gone |
| `#pragma once`, a type, an inline the test mocks, real header first | yes | The same |

The second form stops there on purpose. Its `#error` says why, but nobody sees it. What is left are options 1 to 3, and `REPORT_guidance.md` records that option 2 mostly fails.

## 11. A notice that is no longer true

In finding 2, and in `n_1459_two_drivers` (`listed`), the branch logs `Multiple files matched 'drivers/sensor.c' but chose 'lib/drivers/sensor.c' … Add more path to 'drivers/sensor.c' at its point of reference`. The branch then uses `src/drivers/sensor.c`. The directive already says `src/drivers`.

## Unproven, or no worse than master

- **`p6`, a wrong pass master shares.** Under `:treat_inlines: :include`, with `cfg.h`→`board.h`→`led.h` in one directory, the second form runs the real `led_read()` (7, not the mock's 9). Master stops on this project. But it gives the same 7 where `cfg` is a plain source, since isolation goes one level deep.
- **`a12`, the same.** A `static` in a header that a searched header includes is read as a copy. Where the lookup finds the header, master reads the same copy.
- **Left-over files.** `*.d.second_form` stays behind a killed build whose next build doesn't need the second form. `*.d.isolated_retry.second_form` stays once a project no longer needs it. I saw no harm from either.
- **Finding 1 in other layouts.** I looked for a third layout where only the second form reads a header, and found none. Two tested modules are safe, since the module's own Partial reads the header too.
- **Finding 2 without `gcov`.** Bullseye asks for originals too. I couldn't run it.

## What held

- **The 235 projects,** 478 variants: 317 the same, 159 fixed, 2 stop. Both are the settled `t_link_by_name` and `w_link_option` (`as_is`). Of the 241 that built on master, 235 give the same mocks, runners, code and data, object by object. The other six are the two settled ones, two orders of `u_becomes_needed`, which master fails in a later build, and two gcov projects. In those two, and in ten random ones, the code is the same and gcov's own data differs.
- **105 new projects,** by hand. Only finding 2 stops. 62 of the 119 builds went from stopped to passing.
- **200 random projects,** each with an expected value worked out from its graph: 3 to 5 modules, tested, mocked, plainly mocked or real, over directories, guards, inlines, `gcov`, and the four preprocessor values. 133 build on master, and all 133 pass on the branch. 16 are fixed. None gave a wrong value.
- **Twenty forms of a variable in a header,** function pointers, arrays, `asm` names, `__thread` and more: no build passes. 19 stop at the test. `static int (V);` stops at the Partial's source, since the Partial leaves `V` out, as on master.
- **Delta builds.** Nothing changed, a type grown, the cause gone and back, a variable added and taken away, a new flag, a new define, a deleted types header, deleted objects, deleted `.d` files, and switches among all four values of `:use_test_preprocessor`: each object's code, data and symbols, and each generated file, match a clean build. Deleted `.d` files aren't written again until something compiles. A build killed before or after the second compile recovers too, except as finding 1 says.
- **Fallback.** Findings 3 to 6 give the same answers under all four values of `:use_test_preprocessor`. The ordinary #1463 layout passes under all four.
- **Failures.** A mistake in a test, a source or a header, exit 77, a signal in both compiles, four tests failing at once, and a compiler that doesn't exist: the same message and exit status 1 as master. A plugin's `post_compile_execute` sees two compiles for each file, and in a clean build the object is absent after each that failed. In a delta build GCC leaves the old one. A signal in the first compile alone lets the second pass, as the plan says.
- **`compile_commands.json`** has one entry a file, and it is the form that compiled.

Layouts among the hand-written ones: a vendor SDK, two boards by `TEST_INCLUDE_PATH()`, one header that includes all, `:files` lists, a mixin, generated sources, Kconfig's `-include`, CMSIS registers, FreeRTOS macros, assembly, gcov, FFF, plain mocks beside Partials, a module tested and mocked at once, C++ guards, headers that include each other, `#undef` after use, per-test defines, and Latin-1, empty, unbalanced or assembly text in a header only the search finds.

## Not checked

- Windows and macOS, Bullseye, GCC's MC/DC, and response files.
- Findings 1 and 2 with the plugins other than `gcov`.
- The specs, unit, integration, contract and system. I ran none.
- GCC 14 and clang beyond findings 1 and 3 to 7, and p6. The 235 projects, the random ones and the rest ran with GCC 13 alone.
- Whether two threads can clash over one `.d.second_form`. Nothing suggested it.
- Debug sections of objects. They hold the directory, so I compared code, data and symbols.
- FFF ran with Partials that need the second form, in one project only.
