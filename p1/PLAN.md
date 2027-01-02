# P1 plan: one value for a path, and one set of files for a build


## Overview

P1 fixes two causes of wrong builds. Ceedling spells one path in several ways and compares the texts. And it lists a project's files while it loads, before hooks and dependency fetches have written theirs.

It ships as one PR. Its commits come in two halves, which this plan calls P1a and P1b:

| Half | What it does | Catalog entries |
| --- | --- | --- |
| **P1a, `PathRef`** | One value reads a path, whoever wrote it: the launcher, the project file, a build directive or a compiler. Lists compare paths by the place it gives, and two links to one file count as one | DC-007, DC-045, DC-046, DC-047, DC-090, DC-091, DC-092 |
| **P1b, `Collectinator`** | Files are collected once for each build, right after that build's hooks | DC-061, DC-062, DC-072, DC-073, DC-075, DC-095 (#959) |

**What a user can notice:**

| # | | Before | After |
| --- | --- | --- | --- |
| 1 | P1b | A source or test that a hook writes, or an earlier task such as `module:create` in `ceedling module:create[uart] test:all`, is built on the second run | It is built on the first |
| 2 | P1b | `:include: [gen]`, for a directory that a hook or a fetch makes, stops the load | The build runs. An entry that still names nothing after the hooks stops it there, with exit code 1 as today. So do `ceedling check` and `cppcheck:` |
| 3 | P1b | `clean`, `files:*`, `paths:*` and `summary` stop on a misspelled entry | They run. The listing tasks warn of it |
| 4 | P1b | `test:test_gen`, for a test a hook writes, never builds | It builds. A misspelled name runs the fetch and the hooks before it stops |
| 5 | P1b | `inc/a$HOME` in `:paths` breaks in the shell, with the tool's own error | Ceedling warns as it loads |
| 6 | P1a | On macOS and Windows, `#include "Uart.h"` for `uart.h` stops Ceedling, though the compiler accepts it | It builds. `test:UART` and a Partial named that way do too. Linux is unchanged |
| 7 | P1a | A source that holds `#include "lnk/../a.h"`, where `lnk` is a link, can keep a stale object after `a.h` changes | It compiles again |
| 8 | P1a | A header named `a$b.h` makes its sources compile on every build | They compile once |
| 9 | P1a | A mixin and a link to it both merge | It merges once, as two spellings of one path do today |
| 10 | P1a | `-:test/uart/test_x.c` leaves the file in when it is a symbolic link, and says nothing | It leaves it out |
| 11 | P1a | A release whose `:source` holds a file and a link to it stops with `duplicate symbol` | It links. The source is compiled once |

**What stops or changes for a project that builds today.** Each gets a BreakingChanges entry:

| # | | The user's line | Before | After |
| --- | --- | --- | --- | --- |
| 1 | P1a | `test/uart/test_uart_port.c` and `test/spi/test_spi_port.c`, two links to `test/common/port_checks.c` | `test:all` runs both, each with the headers beside it | `test:all` runs one, and a warning names the other. If the other was the one that failed, the exit code goes from 1 to 0. `test:test_uart_port` still runs the one it names |
| 2 | P1a | A release with `src/a/uart.c` and `src/b/uart.c`, two links to one source, where each folder's `cfg.h` names the function it defines | Both compile, and the release links | One compiles, and a warning names the other. The link then stops with `Undefined symbols`. It doesn't stop for a library, or where a weak default stands in: then the code is missing, and only the warning says so. Two links to a source that registers itself (`__attribute__((constructor))`), or that reads `__FILE__`, lose one of the two with no warning |
| 3 | P1a | `TEST_SOURCE_FILE("src/my\"port.c")` | Skipped without a word | Stops, and says why |
| 4 | P1a | `--project=~bob/p.yml`, `--logfile=~bob/out.log` or `CEEDLING_PROJECT_FILE=~bob/p.yml` in a file that no shell expands | Reaches the home directory of the account `bob` | Names a directory `~bob` in the working directory, as `:paths` does. `--project ~bob/p.yml`, with a space, still reaches Bob's home, since the shell expands it |
| 5 | P1a | `vendor/sdk/../port/inc`, where `vendor/sdk` links to `shared/sdk-2.1`. In `:paths`, `:files`, `TEST_INCLUDE_PATH()`, `--project` or `--logfile` | Reads `vendor/port/inc`. But `:paths` and `:files` already stop unless `shared/port/inc` exists too | Reads `shared/port/inc`, as the compiler and the shell do. In the first three, Ceedling says so where both exist. Where only `vendor/port/inc` does, `TEST_INCLUDE_PATH()` now stops as the other two do. The two options say nothing. `--project` stops where the file isn't there, and `--logfile` makes the directory. `ceedling new vendor/sdk/../fresh` makes `shared/fresh/`, where it made `vendor/fresh/`, and `upgrade` and `example` read their path the same way |
| 6 | P1a | `:mixins: :enabled: [dev.yml, strict.yml, site.yml]`, where `site.yml` links to `dev.yml` | `dev.yml` merges again last, and its values win | It merges once, first, and `strict.yml` wins. The same for `CEEDLING_MIXIN_<n>`. Two `--mixin` options that name one file keep the last, as two equal texts do today. So `--mixin=mix/dev.yml --mixin=mix/strict.yml --mixin=./mix/dev.yml` now ends with `dev.yml`, where it ended with `strict.yml` |
| 7 | P1b | A project whose own path holds a `\`, as `~/work/a\b`, on Linux or macOS | `test:all` runs no test and exits 0 | Stops as it loads |
| 8 | P1b | A plugin that changes a collection while a build runs, as in `pre_test` or `pre_link_execute` | The files to build stay as they were. Reports see the change, and so does a tool whose `:arguments` name the collection | Stops, naming the plugin's file and line |
| 9 | P1b | A plugin that uses `COLLECTION_PATHS_INCLUDE` as an Array | Works | It is a `PathList`, like the file lists from P0, and holds each directory once. P0's table of edits covers it |
| 10 | P1b | A plugin takes `test_b.c` out of `COLLECTION_ALL_TESTS` in `pre_test_build` | That build's `test:all` runs it all the same, and a later build in the command doesn't | `test:all` leaves it out |
| 11 | P1b | A plugin takes slow tests out in `setup`, by giving `redefine_element` a shorter list, and a hook writes another slow test | The first build doesn't know the new test, and the second leaves it out | The first build runs it. `redefine_element` with a block leaves it out of both |
| 12 | P1a | `:files: :source: ['-:src/uart.c']`, where `src/uart.c` is a link, and a test or the release needs its code. The same under `:support` | The entry does nothing, and says nothing. The build passes. Where the file it links to is listed too, the entry takes out that one in its place | The entry leaves out the link, and that alone. The link step stops with `undefined reference` |
| 13 | P1a | `:files: :test: ['-:test/test_x.c']`, where that is a link, and the command `ceedling test:test_x` | It runs | Stops with `Found no file`, as for any test left out |

**What does not change:**
- Which files a project without hooks, fetches or links collects, and their order.
- What a test compiles for a linked source. `TEST_SOURCE_FILE("src/board_b/uart.c")` compiles that link, with the `cfg.h` beside it, also where `src/board_a/uart.c` links to the same file.
- `Foo.c` beside `foo.c` on Linux, and in a directory of a Mac's disk that keeps letter case.
- Every command line of a project without links, but for two things. There is one search path fewer where two entries spell one directory. And `-L` no longer names the build directory's own directories for a glob such as `:libraries: [./**]`.
- A mock, and `TEST_SOURCE_FILE()`, must still spell a name's letter case, on every platform (contract row `RES-020`).
- A `\` in `TEST_SOURCE_FILE()` and `TEST_INCLUDE_PATH()` separates directories on every platform, as in `:paths`.
- The format of every cache. P1a changes no build path, so an upgrade rebuilds nothing for it.

**Not in P1:** `TEST_SOURCE_FILE()` lookup and include text (P2), build paths (P3), search order (P4), the release's library order and misses for single-file tasks (P5), quoted Partial directories (P7c), tool templates (P8).

## Settled points

**From the draft's twelve open points:**

1. **`Matchinator`** doesn't change. The draft would switch it to the key, which reads the disk. That made a no-op build 25% slower (`out/perf_ask.txt`), and none of the 18 link projects needed it. A name that differs in letter case is found on a miss instead (see "Letter case").
2. **`CollectionIndexes`** stays. It makes an index again when a collection's files change. Each collection now keeps one object for the run, so that gives one index for each set, and for the headers that `TEST_INCLUDE_PATH()` adds. Its maps of names stay exact text.
3. **Frozen lists.** All 25 collections become `PathList`s, `COLLECTION_ALL_SUPPORT` too. So does each `COLLECTION_PATHS_<NAME>` that a project's own `:paths` list makes. They answer everything P0 added.
4. **`CleanList`** needs no change. No pattern of `clean` or `clobber` reads a collection.
5. **Cppcheck's suppressions** keep `revise_filelist`'s result, and leave out the build directory. They become a collection of the plugin's own.
6. **The early `leaves out nothing` warning** ends, since `-:` entries are checked after the fetch.
7. **`redefine_element` in `setup`** keeps working as BreakingChanges tells plugin authors to write it.
8. **P0's table of plugin edits** is still right, each row tried (`out/point2-plugins.txt`).
9. **Equality by place.** Specs compare text. See "How specs compare paths".
10. **Speed.** See "Perf gate".
11. **Size.** One PR, by the interview.
12. **Who builds.** See "Build stages".

**What the interview settled,** 2027-01-01. The log is `paths-rearch-p1-interview-log.md`, and each row was tried on the combined prototype, but for those marked †:

| Q | Question | Answer | What it keeps or replaces |
| --- | --- | --- | --- |
| 1 | One PR or two | One | |
| 2 | Two links to one file | One file | Keeps `PATHS.md`'s rule |
| 3 | A test left out that way | Warn, and go on | |
| 4, 18, 20 | The name of a link left out | Still finds the file. A test or source runs and compiles under the name asked for, and lists show both links | Keeps what 1.2.x compiles. Q20 replaces Q4's "under the path that was kept" |
| 5 | Letter case | A probe asks each directory's disk, with a guard against twins | Keeps D3 and D67 |
| 6, 7 | `\` in the two directives | A separator, as in `:paths` | Replaces D143 |
| 8 | `\"` in them | Stops, and says why | |
| 9 | `~name` in an option | A name in the project, one rule † | Keeps D4 |
| 10 | `..` after a link, with two readings | Warn | |
| 11 | Two builds in one command | Each lists its own files, after its own hooks | Replaces one set for all tests (`EDGES.md`) |
| 12 | An entry that names nothing after the hooks | Stops the build | Replaces a warning (Q33 of the design's interview) |
| 13 | A plugin's late change to a list | Stops the build | |
| 14 | A dependency's `:source` directory | Stays off `-I` | Replaces DC-061's wording |
| 15 | Library directories that plugins add | `-L` alone | Replaces DC-072's single list |
| 16 | A `\` in the project root | Stops the load † | |
| 17 | A quoted Partial directory | The rule of Q7 and Q8 † | Replaces D143. P7c builds it |
| 19 | A release that leaves out a linked source which may read another header there | Warn, and go on | |

**One decision of the design changes without a question,** since the trials left no choice. The collection point was to be the first read of a collection. One read in a plugin's `setup`, or `ceedling summary test:all`, would set it before the hooks, and projects that build today then stop. So it is one explicit call, right after the hooks.

## The design, P1a: `PathRef`

### The value

`lib/ceedling/paths/path_ref.rb`. Immutable. It depends on no DIY object and reads no configuration, so the launcher uses it too.

| Interface | Answer |
| --- | --- |
| `PathRef.of( text, source:, base: nil )` | A value, after the intake rules of its source: `:config`, `:launcher`, `:directive`, `:marker`, `:depfile` or `:list`. `base` is the project root unless given. Another source raises `ArgumentError` |
| `written` | The text as given |
| `spelling` | The text after intake, as relative or absolute as it was written. Markers and dependency files keep this, since `/usr/include/stdio.h` must not become `../../usr/…` |
| `absolute`, `relative` | The path from the root, and from the project root. Links stay as written |
| `real` | Every link followed, a file's own included |
| `place` | Where the path lies: its directory's real path, and its own name, with each name in lower case where its directory folds letter case. Lists compare it, and a compiler finds a header by it |
| `key` | The one file it names: `real`, in lower case by the same rule. `==`, `eql?` and `hash` compare it |
| `to_s` | `relative` |
| `PathRef.absolute( text )`, `.real( absolute )`, `.place( absolute )`, `.key( absolute )`, `.directory_key( absolute )`, `.fold( path )` | The same rules for code that holds text. Lists call these, so a list of 10,000 files makes no 10,000 values |
| `PathRef.folds?( directory )` | Whether names in it fold letter case ("The probe", below) |
| `PathRef.opens?( file, typed )` | Whether the disk opens `file` when its path ends in `typed`: the two places are equal once folded. Asked only when a lookup misses |
| `PathRef.forget` | Empties what it remembers |

`PathRef` is a value at intake. Collections, lists and testables still hold text, so a plugin reads Strings as it does today. P2 and later carry the value further.

### Intake, by source

| Rule | `:config`, `:launcher`, `:directive` | `:marker` | `:depfile` | `:list` |
| --- | --- | --- | --- | --- |
| Escapes | none | as C reads a string, by bytes | make's: see below | none |
| `\` to `/` | every platform, as today | Windows | Windows | Windows |
| `~` | `~/` is the home directory. `~name` is a name in the project | kept | kept | `~/`, as today |
| Spaces at the ends | trimmed | kept | kept | kept |
| Encoding | as given | UTF-8 where the bytes are valid in it | the same | as given |

- **Make's rule.** Before a space or a tab, `2n+1` backslashes stand for `n` and that character. Before `#`, one backslash is the escape, and any others are the name's own. `$$` is `$`. GCC 13, GCC 14 and Clang 18 all write so (`REPORT_key.md`, step 4).
- **Bytes.** GCC writes `é` in a marker as raw bytes, and Clang as `\303\251`. Ceedling reads both as binary today, or as US-ASCII under `LANG=C`, so the name equals no collected `é.h`.
- **`~name` means one thing everywhere.** It is a file or directory of that name in the project, as in `:paths` since 1.2.2. `File.expand_path` reads it as an account's home, and the launcher still calls that in the eight places the checklist names. Each calls `PathRef` instead. So the file checked is the file loaded.

Bob's home holds `p.yml`:

| Command | Today | After P1a |
| --- | --- | --- |
| `ceedling --project=~bob/p.yml` | loads it | stops. The message says how to reach Bob's home |
| `ceedling --project ~bob/p.yml` | loads it: the shell expands `~bob` | the same |
| `ceedling --project=~nosuch/p.yml`, with a directory `~nosuch/` in the project | `user nosuch doesn't exist` | loads it |
| `ceedling --mixin=~mine.yml`, with a file of that name in the project | loads it | the same |
| `:load_paths: ['~mix']` under `:mixins` | `user mix doesn't exist` | reads the directory `~mix/` |
| `ceedling new '~bob/x'`, twice | the second run writes over the first project's file | the second run refuses without `--force` |

### The `..` rule

`lnk` links to `real/sub`. The compiler reads `lnk/../a.h` as `real/a.h`, since it follows the link first. `PathRef.absolute` does the same. Everywhere else `..` collapses as text, so a path without links reads no disk and keeps its spelling. Windows collapses `..` as text, and so does Ceedling there.

**Where the two readings differ, Ceedling says so.** A `:paths` or `:files` entry or a `TEST_INCLUDE_PATH()` with a `..` after a link names `shared/port/inc`. If `vendor/port/inc` exists too, the project may have meant that one, and the build would pass or fail for the wrong headers. In the reviewer's project a passing test then fails (`review`, finding 8). So one message at COMPLAIN names the link, both directories and the one that counts. It is logged once for each text, and only when both exist.

**A `..` that Ceedling adds is text.** `FilePathCollectionUtils#with_parents` joins `..` to each match of a `/**` glob. Where a match is a link, that would climb out of its target, and a stray file there would be compiled. It takes `File.dirname` instead. No spec notices this today, so A1 pins it.

### The key and the place

A path has two answers. Its **place** says where it lies, and its **key** says which file it names. They differ only where the file itself is a link.

| `src/board_b/uart.c`, a link to `common/uart.c` | | Used by |
| --- | --- | --- |
| Place | `/w/src/board_b/uart.c`: its directory with every link followed, and its own name | Lists, indexes and header lookups, since a compiler finds headers by it |
| Key | `/w/common/uart.c`: every link followed, its own too | `==` on a `PathRef`, mixins, and "Two links to one file", below |

In both, a name is in lower case where its directory folds letter case. Two paths with one key are one file:

| Two paths | One place? | One key? |
| --- | --- | --- |
| `src/common/a.c` and `lib/common/a.c`, where both `common` link to one directory | yes | yes |
| `src/a.c` and `./src//a.c` | yes | yes |
| `test/uart/test_x.c` and `test/spi/test_x.c`, two links to one file | no | yes |
| `src/Uart.c` and `src/uart.c` | where the disk of `src/` folds letter case | the same |
| Two hard links to one file | no | no. Nothing in a path tells them apart from two files |

- **Directories** compare by `directory_key`, the real path of the whole. Otherwise a build root that is a link stops the build.
- **Mixins and project files** compare by `key`. A mixin and a link to it must merge once. The first of the two stays, as for two spellings today. Two command line options that name one file keep the last.
- **Few questions to the disk.** A call to the disk takes about 50 µs in a container, and a build names thousands of paths. `real` asks one `lstat` for each path beyond its directory, and calls `File.realpath` only for a link, or where names fold. The first version asked more, and made a small build with nothing to do 8% slower.
- **Lists ask once for each directory,** and never about a file. A list names many files in few directories. So `ListedPath` remembers each directory's place by the directory's text, once the directory exists, and joins the file's name to it. While a `PathList` is made it also carries each directory that doesn't exist yet from one file to the next, since a list of 2,000 objects to come would ask 2,000 times. Two cheap tests, on the directory's text once and on each file's name, send odd texts the long way: those with `~`, a backslash or an outer space. Both ways agreed on 1,090 odd texts (`trials/mine/samekey.rb`).
- **One thread reads each directory.** Ten tests are set up side by side, and all ask for the same search paths first. So a directory is read under a lock that lets the others wait for the answer. Without it, 246 directories were read 595 times, which was most of 70 ms in a build with nothing to do.

**What `PathRef` remembers** is only about paths that exist. A missing file or directory is asked about again, so one made later is read afresh. What can go stale is a link that a hook or a fetch makes or moves, such as `current` → `v2`. So `TestInvoker` and `ReleaseInvoker` call `PathRef.forget` right after the `:pre_test_build` and `:pre_release_build` hooks, and the Dependencies plugin after each fetch and build. P1b's commits move the first two into `Collectinator#point`, and the last into `Collectinator#refresh`.

### Two links to one file

Two links to one file are one file. Ceedling applies that where it matters: when a build picks the tests it runs, and when a release picks the sources it compiles. Its lists hold both links, as today.

`test/spi/test_spi_port.c` and `test/uart/test_uart_port.c` link to `test/common/port_checks.c`. Each folder has its own `cfg.h`:

| Command | Today | After P1a |
| --- | --- | --- |
| `files:test` | lists both | the same |
| `test:all`, `test:pattern[port]` | runs both | runs `test_spi_port`, the first listed, and warns of the other |
| `test:test_uart_port`, `test:path[uart]` | runs `test_uart_port` | the same |
| `test:test_spi_port test:test_uart_port` | runs both | the same. Each was asked for |

**`LinkedFiles`,** in `lib/ceedling/paths/linked_files.rb`, makes the choice. It is a DIY object that composes `file_wrapper` and `loginator`.

| Method | Called by | Answer |
| --- | --- | --- |
| `tests( files )` | `TestInvoker`, with the tests that this build was asked for | The tests to run, one for each key, the first of them. `TestInvoker` then deletes the old results of each one left out |
| `sources( files, search: )` | `ReleaseBuildPlanner`, for a whole release, with its search paths in order. `release:compile:b/uart.c` compiles the path it names | The sources to compile, in the same way |

Where no two files share a key, both give back the very list they were given.

- **Why not in the lists.** A list that held one link of the two, and the other as a hidden name, lost files wherever code edits a list. A plugin that left out `test/spi/` also left out the link under `test/uart/`, and a build that ran one test then ran none and exited 0. A link added with `<<` vanished (`review2`, findings 1 to 5 and 7 to 9).
- **Two boards, one source.** `src/board_a/uart.c` and `src/board_b/uart.c` link to one file, and each folder has its own `cfg.h`. `TEST_SOURCE_FILE("src/board_b/uart.c")` compiles that path and reads board_b's `cfg.h`, as 1.2.x does. `uart.h` alone names both, which gives today's notice. A test that asks for both links compiles both, each with its own `cfg.h`, as today.
- **Support files** are compiled under each link, as today. Two of them may each have a header of their own beside them.
- **Old results.** `test:test_b` leaves results, and a later `test:all` may leave `test_b` out. `ceedling summary` would still count them, a failure mended since included. So `TestInvoker` deletes them, by the same glob that a test's own run uses. That takes the run's marker too, so `test:test_b` runs again when asked for. Coverage data stays until `clobber`, as it does today for any test taken out of a project (`trials/verify2/mine_gcov_gone.sh`).
- **A `-:` entry leaves out the path it names,** and no other link to the same file. `-:test/uart/test_x.c` keeps `test/spi/test_x.c`.

**Where a link is left out, Ceedling may say so.** Both messages are logged at COMPLAIN, once for each path in a run, and the build goes on:

| What is left out | When |
| --- | --- |
| A test | always, since a test that doesn't run could have failed |
| A source, in a release | only where the two links may read different files. Otherwise the two objects are the same, but for `__FILE__` |

**When two objects can differ.** A compiler looks for a quoted file beside the one that names it, and then in the search paths. `LinkedFiles` looks up each quoted name the same way, once from each link, with the release's own search paths:

| From the two links | What it means |
| --- | --- |
| Two different files | Warn |
| A file from one, and none of the project's from the other | Warn |
| One file, by two paths | Look through that file's own names in the same way |
| One path, or nothing, from both | They agree |
| `#include CFG`, a macro, or `#include_next` | Warn. Only the compiler can find the file |

- **What counts as a quoted name** is what `QuotedIncludes` reads, which `HeaderLookup` uses already: `#include`, `#import`, `#embed` and `__has_include`, also after a byte order mark, or with a comment or a split line within the directive. Its `paths` gains `probes: true`, which adds the names that `__has_include` and `#embed` quote.
- **It warns too often** for an `#include` in a block that is off, for two copies of one header, and for a macro that names one file from both links. The message says "may".
- **It stays silent** for `__FILE__` and `assert()`, which puts the path in the object, and for rare spellings: a directive split within the word `include`, trigraphs, line ends of CR alone, and a macro whose name starts with `$`.

`trials/verify2/01_walk_matrix.rb` compiles both links of 46 sources and compares each answer with the two objects.

### Letter case

The disk decides, and it decides for each directory.

| `#include "Uart.h"`, where the disk holds `src/uart.h` | Linux | macOS, Windows |
| --- | --- | --- |
| The compiler | finds nothing | opens `src/uart.h` |
| Ceedling today | stops, naming `src/uart.h` | the same stop |
| After P1a | the same stop | uses `src/uart.h` |

- **The probe.** `PathRef.folds?( directory )` takes one name that the directory holds, swaps its letter case, and asks the disk for it. Found means that names there fold.
- **Its guard.** If the directory's own listing holds the swapped name too, the two are twins, and the answer is that names keep their case. Without the guard, `a.c` beside a link `A.c` to it made a case-keeping directory look like a folding one, and a file was lost.
- **Where a directory can't tell,** because it is empty, missing or holds no letters, its parent's answer counts. A mount point whose parent is on another disk counts as case-keeping, since a wrong answer there only keeps two names apart. The answer is remembered once the directory exists, and a missing directory is asked about again.
- **The finding is logged at OBNOXIOUS,** one line for each directory.
- **A name past ASCII** is used only where swapping its case twice gives it back, which `ß` and `ı` don't.
- **A lookup by another letter case.** `HeaderListings#named` finds a header in a directory, and `FileFinderHelper` already looks for a slip in letter case to write its message. Each finds the listed name that differs only in case, and asks `PathRef.opens?`. So on Linux, where `test_foo.c` is left out and `test_Foo.c` isn't, `test:foo` still stops and doesn't run the other file.
- **One index of names for each directory.** `HeaderListings#named` runs for every search path of every `#include`, and nearly always misses. So each directory's listing carries its headers by lower-case name, and below that by exact name, in a small frozen class, `HeaderListing`. One look answers a miss, as today, and each name is put in lower case once for the whole search. `IncludePathinator#header_listing` already keeps listings between tests, and the index now stays with them. Today each test makes that index again. Without this, a build with 2,000 modules took 16% longer (`out/perf_ask2.txt`).
- **Never for a mock.** `#include "mock_Uart.h"` for `uart.h` gets today's message on every platform. Without that, CMock defines `mock_uart_Init()`, the runner calls `mock_Uart_Init()`, and the link fails with a worse error. `RES-020` records this.
- **Nor for `TEST_SOURCE_FILE()`.** `TEST_SOURCE_FILE("UART.c")` for `uart.c` stops on every platform with today's message, which names `src/uart.c`. P2 decides about that directive. `TestSourceFileLocator` looks such a name up only to raise that error, so once the lookup gives a file it raises the error itself.
- **One check serves both.** `FileFinderHelper#refuse_slip( name, found )` raises today's message where `found` differs from `name` in letter case alone. `FileFinder#find_header_input_for_mock` and `TestSourceFileLocator#locate` call it.
- **`DependencyPathNormalizer`** looks for a name without regard to case when the exact one is missing. On Linux that takes `foo.o` for `Foo.o`, so both compile again on the second build. It now also asks `File.identical?`. It remembers each directory's spelling and each path it has found, which saves more time than all of P1a's new questions take.
- **One fold.** Code that compares paths calls `PathRef.fold`. `ProjectPaths` and `BuildRoots` keep their test for Windows: `PathRef` stands on the first, and P3 replaces the second.

### One search path for one directory

`TestSearchPaths` drops a path whose `directory_key` an earlier one has. With `:include: [lnk, other]`, where `lnk` links to `other`, `-I` names it once, by the first spelling. P4 replaces this.

### Build directives

`TEST_SOURCE_FILE()` and `TEST_INCLUDE_PATH()` read their text as `:paths` reads an entry. `unity.h` defines both as empty, so no compiler ever reads it.

| In `TEST_SOURCE_FILE()` | Today | After P1a |
| --- | --- | --- |
| `"src/drivers/uart.c"`, `"src\drivers\uart.c"`, `"src\\drivers\\uart.c"` | `src/drivers/uart.c`, on every platform | the same |
| `"src/my\"port.c"` | skipped without a word, and then a link error or a missing source | stops, and says why |

- **The scan reads a whole C string,** so `\"` doesn't end it. Text that ends in a backslash, as `"inc\my\"`, is no C string. It is passed on as today, and the compiler's own error is the one the user sees.
- **A limit on Linux and macOS.** A file whose name holds a `\` can't be named in a directive, as it can't in `:paths`. The docs say so.
- **Blocks that are off.** Ceedling reads a test's text, and not what the preprocessor keeps. So an escaped quote within `#ifdef _WIN32` stops on Linux too, as Ceedling acts on that directive there today.
- **The message names no line.** `TEST_SOURCE_FILE()` is read from preprocessed text, whose lines differ from the file's. It quotes the directive as written.
- **A quoted Partial directory** takes the same rule, by the interview. Every one is refused today, and P7c gives them their meaning. P1a leaves them refused.

### Who reads a compiler's names

| Class | Reads |
| --- | --- |
| `PreprocessinatorLineMarkerIncludesExtractor` | line markers |
| `PreprocessinatorReconstructor` | line markers, to find its own file's lines |
| `GccDependencyParser` | `.d` files |
| `PreprocessinatorBareIncludesExtractor` | make rules of the bare pass |
| `QuoteIncludeIsolator::Isolation` | `.d` text, to put original paths back |

All five take `PathRef.of( …, source: :marker )` or `:depfile`. `GccDependencyParser` reads thousands of names, and nearly all are plain: ASCII, with no `\`, no `$` and no `/` at the end. It returns those as they are, without making a `PathRef`. Two names stay wrong, since nothing in the file tells them apart: Clang writes `a\b.h` as `a/b.h`, and a tab without an escape. Such a header makes its sources compile on every build, as today. KnownIssues says so.

## The changes of P1a, in commits

One branch, `paths/p1-collections`, off `next_version`. P1a's commits come first, then P1b's, and the user docs last. Test-first. After every commit, units, FFF and integration pass on the host, RuboCop shows 0 new offenses, and the branch is a safe place to stop. A red spec lands `pending` (D117), and the commit that greens it removes the `pending`.

| # | Commit | Files | Red first |
| --- | --- | --- | --- |
| A1 | **Pins and red specs.** No code in `lib/` changes | `spec/system/path_handling_probes_spec.rb`, `spec/system/mixin_ordering_spec.rb`, `spec/integration/filesystem/file_path_collection_utils_spec.rb`, `spec/integration/bin/launchinator_spec.rb`, rows `RES-047` to `RES-050` and `PART-035` | See "P1a: tests" |
| A2 | **`PathRef`, the probe, lists that compare by its place, and `LinkedFiles`** | `path_ref.rb`, `linked_files.rb`, `includes/quoted_includes.rb`, `objects.yml`, `listed_path.rb`, `path_list.rb`, `collection_index.rb`, `header_search.rb:215`, `path_spellings.rb`, `file_path_collection_utils.rb`, `file_path_utils.rb`, `build_root_policy.rb`, `test_search_paths.rb`, `header_reach.rb`, `derived_search_path_notices.rb`, `partializer.rb`, the sites that fold, `dependency_path_normalizer.rb`, `test_invoker/test_invoker.rb`, `release_invoker/release_invoker.rb`, `release_invoker/release_build_planner.rb`, `dependencies.rb`, and their specs | `path_ref_spec.rb` in both tiers, and `linked_files_spec.rb`. The link examples go green |
| A3 | **The launcher** | `projectinator.rb`, `cli_helper.rb`, `composinator.rb`, `mixinator.rb`, `actionator.rb`, `app_cfg.rb`, `installation.rb`, and their specs | The mixin and `~name` examples go green. All sites in one commit: half converted, the launcher checks one installation and loads another |
| A4 | **Names from compilers** | The five classes above, and their specs | `gcc_dependency_parser_spec.rb`, `preprocessinator_line_marker_includes_extractor_spec.rb` and the others. The stale-object example goes green |
| A5 | **Build directives,** and the message for a `..` with two readings | `constants.rb`, `test_context_extractor.rb`, `include_pathinator.rb` and `configurator_paths_validator.rb` | `test_context_extractor_spec.rb`, `RES-050` |
| A6 | **A lookup by another letter case,** and the shared index of header names | `header_search.rb`, `include_pathinator.rb`, `file_finder_helper.rb`, `test_source_file_locator.rb` | `RES-047`, `RES-048`, `PART-035` |
| A7 | **Developer docs** | See "Docs and Changelog" | None |

**Comments.** The maintainer's rule covers `lib/`, `bin/`, `plugins/` and specs, in both halves, and goes word for word into every cloud brief that writes code:

> All changed and new code should include terse comments that explain the motivation and mechanism, reserving verbosity for explanations of complex or idiosyncratic code. Comments should not mention history, bug fixes, or plan elements. They should speak to the code as it is and what it is accomplishing.

Existing comments beside changed code are brought to the same rule.

**Checks per commit,** in both halves. On the host: `spec/units`, `spec/integration` in four groups with `PARTIALS_GENERATION_CC=gcc-14`, and `plugins/fff`. In the container: the trial scripts the commit's rows name, against unchanged `next_version`, and the contract rows of the areas it touches.

## P1a: the checklist

Paths are under `lib/ceedling/` unless they start with `bin/`, `plugins/` or `spec/`.

| Site, at 5de7bdd2 | Conversion |
| --- | --- |
| `paths/listed_path.rb:38-43`, `:60-62` | Two answers in place of one. `place` says where a path lies, and `key` which file it names. The module's comment says what it asks the disk |
| `test_invoker/test_invoker.rb`, where a build has its tests | `LinkedFiles#tests`, on the list or what the lambda gives. The results of each test left out are deleted, so it also composes `file_path_utils` and `file_wrapper` |
| `release_invoker/release_build_planner.rb:41` | `LinkedFiles#sources`, for a whole release alone. `state.search_paths` is set ahead of it |
| `includes/quoted_includes.rb`, `paths` | `probes:`, off unless asked for |
| `paths/collection_index.rb:32`, `:47` | `ListedPath.place` in place of `ListedPath.absolute`. Otherwise `real/a.c` isn't found in an index that holds `lnk/a.c`, where `lnk` links to `real` |
| `includes/header_search.rb:215` | `ListedPath.place`, in place of its own fold by `WINDOWS` |
| `paths/path_list.rb`, `paths/collection_indexes.rb` | No change but their comments. Each compares by `ListedPath.place` already, and that now follows links to directories |
| `filesystem/file_path_utils.rb:612-620`, `mirror_build_objects` | One object for each `ListedPath.place`, so a test that asks for two links to one source gets both |
| `includes/header_reach.rb` | A first look at names is by lower case on every platform. The place then decides |
| `filesystem/path_spellings.rb:16-18` | `key` calls `PathRef.fold`. `nearer` folds a path once, and then climbs in its key |
| `filesystem/path_spellings.rb:34-38`, called at `filesystem/file_path_collection_utils.rb:131` and `:162` | A revision that names a file keeps the file's own name, where that is a link. A directory is followed whole |
| `filesystem/file_path_collection_utils.rb:64`, `:88`, `:173` (real), `:69`, `:99`, `:131`, `:162` (absolute) | `PathRef` |
| `filesystem/file_path_collection_utils.rb:143` | `File.dirname( dir )` in place of `File.join( dir, '..' )` |
| `config/build_root_policy.rb:29`, `:42`, `:43` | `PathRef` |
| `test_invoker/test_search_paths.rb:23-43` | One path for each `directory_key`, in all three lists |
| `test_invoker/derived_search_path_notices.rb:41-44` | `PathRef.directory_key` |
| `includes/include_pathinator.rb:198-201`, `installation.rb:56-59` | `PathRef.key` in place of their own Windows test |
| `partials/partializer.rb:319`, `:386` | `PathRef`'s `real`. The question there is whether two headers hold the same content |
| `bin/projectinator.rb:35`, `:43`, `:71`; `bin/cli_helper.rb:254`; `installation.rb:27`; `bin/app_cfg.rb:147`; `bin/actionator.rb:171`, `:184` | `PathRef.of( …, source: :launcher ).absolute` |
| `bin/composinator.rb:34`; `bin/mixinator.rb:91`, `:134-137` | Compare by `key`. Inline YAML is no path, so the comparison skips it: on a folding disk two texts that differ in case would otherwise be one. Two command line options that name one file keep the last, as two equal texts do |
| `preprocess/preprocessinator_line_marker_includes_extractor.rb:93`, `:287-299` | The pattern reads a whole C string. `canonicalize_marker_path` is `PathRef.of( …, source: :marker ).spelling` |
| `preprocess/preprocessinator_reconstructor.rb:323`, `:333`, `:411-412` | The same, each distinct name read once for each output |
| `dependencies/gcc_dependency_parser.rb:47-49`, `:82-84`; `preprocess/preprocessinator_bare_includes_extractor.rb:53-64`; `quote_include_isolation.rb:23`, `:62-72` | `:depfile`, each distinct name read once for each file |
| `dependencies/dependency_path_normalizer.rb:67` | `File.identical?` beside the case-blind match. Each directory's spelling and each path found is remembered, and a listing is a Set |
| `includes/header_search.rb:15-50`; `includes/include_pathinator.rb:164-175` | `HeaderListing`, kept by `header_listing` in place of a plain list |
| `includes/header_search.rb:26-28`; `filesystem/file_finder_helper.rb:117-134` | `PathRef.opens?` after an exact miss. `refuse_slip`, called at `filesystem/file_finder.rb:40` and `test_source_file_locator.rb:33`, where the case must match |
| `constants.rb:120-121`; `test_context_extractor.rb:314`, `:406-428` | The scan reads a whole C string. Intake is `:directive`, with `\\` read as one separator, and `\"` raises |
| `includes/include_pathinator.rb:52-61` | The not-found message, and its form for a path through a link, used only where the other reading exists. The check still takes a file, as today |
| `config/configurator_paths_validator.rb`, `includes/include_pathinator.rb:52-61` | The message for a `..` after a link, where both readings exist |
| `test_invoker/test_invoker.rb:45`, `release_invoker/release_invoker.rb:38`, `plugins/dependencies/lib/dependencies.rb:80`, `:86` | `PathRef.forget` after it |

**Left as they are:** `app_cfg.rb:28`, which reads Ceedling's own location; `bin/migration/`; `library_resolver.rb:60`, `:88` and include text (P2, P5); four comparisons that take `..` as text, at `preprocess/preprocessinator_includes_handler.rb:409-411`, `test_invoker/test_build_executor.rb:943-947`, `filesystem/path_matcher.rb:170-174` and `plugins/gcov/lib/console_reportinator.rb:248`, `:263`, for which no project was found that P1a changes; the folds on every platform in `PathMirror`, the Partializer's names and the two specialists (P5, P7b); `Matchinator`.

### Specs that change

**One helper for letter case.** Today a spec sets `ProjectPaths::WINDOWS` to say whether names fold. Now the disk says it, so such a spec would pass on Linux and fail on a Mac, or the reverse. `PathRefSpecHelper` gives `names_fold` and `names_keep_case`, which set the probe's answer. Every row marked ◆ takes one of them, and no expected value changes.

| Spec | Change |
| --- | --- |
| ◆ `spec/units/paths/path_list_spec.rb:222`, `:232` and its fuzz group, `collection_index_spec.rb:164`, `:214`, `matchinator_spec.rb:71`, `:117`, `:150`, `:206` | The helper |
| ◆ `spec/units/filesystem/path_spellings_spec.rb:15`, `:21`, `file_finder_helper_spec.rb:83`, `:88`, `:221`, `:246`, `:251`, `:257` | The same |
| ◆ `spec/units/includes/header_search_spec.rb:71`, `prioritized_headers_spec.rb:65`, `spec/units/test_pipeline_helpers_spec.rb:131` | The same |
| ◆ `spec/units/diagnostics/header_collision_specialist_spec.rb:388-428`, `prerequisite_header_specialist_spec.rb:251-263`, `spec/units/config/configurator_builder_spec.rb:394` | The same. They spell a drive's letter two ways, which the key folds on Windows |
| `spec/units/dependencies/dependency_path_normalizer_spec.rb:51`, `:60` | `File.identical?` is stubbed beside the listing |
| `spec/units/preprocess/preprocessinator_line_marker_includes_extractor_spec.rb:206`, `:219` | A climb in a marker stubs the link test. The Windows marker doubles its backslashes, as GCC and Clang write them |
| `spec/units/quote_include_isolator_spec.rb:661` | The backslash case stubs `WINDOWS`, since elsewhere `\` is part of a name |
| `spec/units/paths/path_list_spec.rb:128` | "never looked up on the disk" becomes "asks the disk only about its directory". It still expects no `Dir.glob` |
| `spec/units/test_invoker_spec.rb`, `spec/units/release_build_planner_spec.rb` | Each passes the new dependency, `linked_files`, and `TestInvoker`'s also `file_path_utils` and `file_wrapper`. No expected value changes |
| `spec/units/includes/include_pathinator_spec.rb:267`, `:276` | The new message |
| `spec/units/installation_spec.rb:104-131`, `spec/units/bin/mixinator_spec.rb:312`, `spec/units/bin/launchinator_spec.rb:29` | The stub of `File.realpath` moves to `PathRefSpecHelper` |
| `spec/units/config/build_root_policy_spec.rb:18-19`, `spec/units/filesystem/file_path_collection_utils_spec.rb:22`, `spec/units/test_context_extractor_spec.rb:28` | The same, for `ProjectPaths.real_absolute` |

The combined prototype was run on Linux and on a Mac. Every unit example that fails on either is in this table or in P1b's. It lacks some of the messages.

## P1a: tests

### How specs compare paths

`==` on a `PathRef` or a `PathList` says which file is meant. A wrong spelling of the right file passes. So:

1. `PathRefSpecHelper` gives a matcher that compares text: `expect( list ).to be_spelled( 'src/a.c', 'src/b.c' )`, and `expect( ref ).to be_spelled( written: './src/a.c', relative: 'src/a.c' )`. A working one is in `text`'s `equality_spec.rb`.
2. `path_ref_spec.rb` gives each intake rule every spelling, each a literal. No expected value comes from `PathRef.of`.
3. `==` has one group of examples of its own, with the pairs that must be one, as two links to one file, and those that must stay apart, as two hard links.
4. An argument to a double is checked with `satisfy` or `be_spelled`, never `with( ref )`.
5. A spec reads the specs' code and fails on `eq(`, `match_array(` or `with(` holding `PathRef.of(` outside `path_ref_spec.rb`.
6. Three planted faults must each fail a spec: directories spelled `./src`, files spelled `./src/a.c`, and files spelled from the root. Today 13 examples catch each.

### Specs commit A1 adds

All but the last three are in `path_handling_probes_spec.rb`, on Linux and macOS.

- **Red.** `two_tests_fail`: two links to one test file, where the second fails. One runs, and a warning names the other. So that the loss is on record, the example expects exit code 0.
- **Red.** `minus_link`: `-:test/uart/test_common.c` leaves out the link alone. The other link to that file runs, and nothing warns.
- **Red.** A release whose `:source` holds a file and a link to it. It links.
- **Red.** A release whose two links read a `cfg.h` of their own. The warning names both links and the header. The same where `cfg.h` lies beside one link alone, where a header linked beside both includes it, for `#include CFG`, for `#import`, for `__has_include("cfg.h")`, and for a byte order mark, a comment or a split line in the directive. And once more with a test file below `:source`.
- **Red.** A source beside its own header, and a link to the source alone elsewhere, with both directories on `:include`. The release links, and nothing warns.
- **Red.** Two links to one test. `test:test_b` fails, the source is mended, `test:all` passes, and `summary` counts one test and no failure.
- **Pin.** `test/spi/test_spi_port.c` and `test/uart/test_uart_port.c`, two links to one test. `test:test_uart_port`, `test:path[uart]` and `gcov:test_uart_port` each run that path, and `test:test_other` and a plugin's own task warn of nothing.
- **Pin.** A plugin in the same project. `reject`, `-` and `select` by directory keep the other link, and so does `reject` on a release's sources. A linked source added with `<<` is found by `TEST_SOURCE_FILE()`, and a linked test added so is runnable by name.
- **Pin.** Two support files that link to one file, each with a header of its own beside it. The test links.
- **Pin.** A release source that a test file links to, where the test's directory sorts first and both lie below `:source`. The release compiles it.
- **Pin.** Two linked sources and a test that includes `uart.h` alone. Today's notice, "may use the wrong file", stays.
- **Red.** `-:src/uart.c`, where that file is a link. It is left out.
- **Pin.** `two_variants`: `TEST_SOURCE_FILE("src/board_b/uart.c")` and the same for board_a, two links to one source. Each test sees its own board's `cfg.h`. And one test that asks for both links, which compiles both.
- **Pin.** `src/uart.c`, a link to `src/impl_uart.c`, and a test that includes `uart.h`. It builds.
- **Pin.** A build root that is a link.
- **Red.** `#include "lnk/../a.h"` in a source, with another `a.h` beside it. An edit to the one compiled rebuilds.
- **Red.** A header named `a$b.h`. The second build compiles nothing.
- **Red.** `:include: [vendor/sdk/../port/inc]` with a `port.h` of another value in each place. The test sees `shared/port/inc`'s.
- **Red.** The log of that build names both directories. This one stays `pending` until A5, which has the message.
- **Pin.** `test_foo.c` left out beside `test_Foo.c`. `test:foo` stops on Linux. Red where `test_foo.c` is a link to `test_Foo.c`, since today `-:` leaves a link in.
- **Pin.** A directory that holds `a.c` and a link `A.c` to it, on Linux. The build finds both names, and still tells `Foo.c` from `foo.c` beside them.
- **Pin,** `launchinator_spec.rb`: `--mixin=~mine.yml` for a file of that name, and `--mixin=~odd` for `mix/~odd.yml` in a load path. **Red,** the same file: `--project=~name/p.yml` for a directory of that name, and the message where there is none.
- **Red,** `mixin_ordering_spec.rb`: a mixin and a link to it merge once, for the project file, the environment and `--mixin`, with another mixin between. Inline mixins that differ only in case both merge, which passes today.
- **Pin,** `file_path_collection_utils_spec.rb` (integration): `src/**` where `src/port` links to `other/deep`, and a stray `other/a.c` that must not be collected.

### Retained fuzz

- `path_ref_spec.rb`: random text by source, with separators, `~`, `..`, drive letters and escapes. Intake is the same when run twice, but for escapes. `==` agrees with `key`.
- `path_ref_spec.rb`: random in-memory trees of links, where some directories fold letter case and some don't. `absolute`, `place` and `key` agree with a small reference that walks as the kernel does. A directory that is asked about, and made afterwards, folds the same.
- `path_list_spec.rb`: the fuzz group P0 added gains links, to files and to directories. The list and `-` agree with a plain Array compared by `place`.
- `linked_files_spec.rb`: random headers and links beside two links to one source. A small reference expands both texts as a compiler does. Where its two results differ, `LinkedFiles` must warn. It may also warn where they don't. The random texts hold `__has_include`, `#import`, byte order marks, comments and split lines.
- The escape rules: random C strings and make names, each written by a reference and read back.

Each group is written in the commit that adds its code: the first four in A2, and the escape rules in A4 and A5. Stress and mutation runs are in "Fuzz, stress and mutation".

### Old against new

| Script, in `p1/` | Projects | What may differ |
| --- | --- | --- |
| `links_here.sh`, `links_mac.sh` | 18 link projects, on Linux and macOS | `two_tests`, `two_tests_fail` and `minus_link`, as "What stops or changes" says |
| `mine/q3both.sh`, `mine/variants_src.sh`, `mine/rel_variants.sh`, `mine/one_test_two_names.sh` | A link by each way in, two boards in two tests, in one test, and in a release | As `out/both/r2/` holds them |
| `review2_here.sh` | The 27 scripts of the second review: plugins' edits, releases, hooks, notices, `-:` entries, launcher | As `out/both/r2/review2/` holds them. `trials/review2/diff.py` lists only what differs |
| `verify2_here.sh` | The 12 scripts of the second verification: what a release warns of, old results, `-:` entries, static libraries | As `out/both/r3/verify2/` holds them |
| `mine/missing_dir.rb` | A directory asked about before it is made, on a folding disk. Drives in two letter cases | Nothing |
| `trials/` `case_projects.rb` | 29 runs on this Mac's volume and on a case-sensitive image | The three cases in "Letter case", on the folding volume alone |
| `mine/samekey.rb` | 1,090 odd texts, by `ListedPath`'s short way and its long way | Nothing |
| `odd_names.rb`, `names.rb` | Headers with odd names, GCC and Clang | Rows 7 and 8 of "What a user can notice" |
| `fuzz.rb` | 1,600 random trees | Only links, `..` after a link, and spaces at the ends. Its planted fault must be caught |
| `dots.sh`, `directives.rb`, `launcher.sh`, `inline.sh` | Each way in | The tables in `REPORT_text.md`, as this plan changes them |

### Contract rows

| Row | Project | On Linux | On macOS and Windows |
| --- | --- | --- | --- |
| `RES-047` | `#include "Uart.h"` for `uart.h`, in a test | stops, as today | builds |
| `RES-048` | `ceedling test:UART` for `test_UART.c`, whose source is `uart.c` | stops, as today | builds |
| `RES-049` | `TEST_SOURCE_FILE("src\drivers\uart.c")`, and the same with `/` and `\\` | builds, as today | the same |
| `RES-050` | `TEST_SOURCE_FILE("src/my\"port.c")` | stops, and says why | the same |
| `PART-035` | `TEST_PARTIAL_PUBLIC_MODULE(Uart)` for `uart.c` | stops, as today | builds |

- **`RES-020` must not change.** No other row may either.
- **Links get system specs and no row.** A row can't hold a link, and Windows needs a privilege to make one.
- **Windows recordings** come from the first CI run, so the PR needs a second.

## The design, P1b: `Collectinator` and the collection point

### Today, and after

A project lists `:source: [src]`, and a plugin's `:pre_test_build` hook writes `src/gen.c` and `test/test_gen.c`.

| Command, on a clean checkout | Today | After P1b |
| --- | --- | --- |
| `ceedling test:all`, first run | `test_gen` isn't built. Exit 0 | `test_gen` is built and run |
| `ceedling test:all`, second run | `test_gen` is built | the same |
| `ceedling test:test_gen`, any run | stops with ``Found no file `test_gen.c` in search paths`` | builds |
| `:include: [gen]`, a directory the hook makes | stops at load | builds |

The cause is one fact. Ceedling lists a project's files while it loads, and hooks and fetches run later. P1b lists them for a build right after that build's hooks.

### When a list is made

| When code reads a collection | What it gets |
| --- | --- |
| While Ceedling loads: a plugin's `setup`, a `.rake` file, a `:pre_build` hook | The preview: the files there now |
| In a task's body, before its build: `test:pattern`, a plugin's own task, `summary`, `module:create`, cppcheck, `files:*`, `paths:*` | The preview, made again since loading |
| In `:pre_test_build` or `:pre_release_build` | The preview |
| After the hook, while the build runs | The build's own set, frozen |
| From that build's `:post_test_build` or `:post_release_build` on | What that build used, and open to change again. A change counts for later builds, so a plugin may narrow the tests in `pre_test_build` and put them back in `post_test_build` |

**The collection point** is one call, right after the hook. `TestInvoker#setup_and_invoke` runs inside `Collectinator#build( :test )` and calls `point` after `:pre_test_build`. `ReleaseInvoker#setup_and_invoke` does the same with `:release`, after `:pre_release_build`. Nothing else sets a point, so no read can set one early.

- **Each build makes its own set.** `ceedling test:all gcov:all release` runs three builds, and each lists the files after its own hook. So a file that a hook writes for the gcov build alone is in that build, and a plugin that changes a list in `pre_test_build` may do so in each. One set shared by every test build would stop the second change (`review`, finding 1).
- **A constant answers for the build that runs.** In a release, `COLLECTION_ALL_SOURCE` is the release's list, so a release tool that names one gets it.
- **The preview is kept until something may have written files.** `PluginManager` drops it after each hook that runs ahead of a point, `Collectinator#build` as a build starts, `rakefile.rb` once every `.rake` file is loaded, and the Dependencies plugin after each fetch and build.
- **The build roots are written at each point,** since a hook may have made a directory that needs a short name. `FilePathUtils#build_roots` compares the list's text, not its object. Every reader holds one object for the whole run, so a check by object would keep the first answer (`review`, finding 15).
- **What a build remembers, the next one forgets.** `forget_header_listings` also clears the headers that `TEST_INCLUDE_PATH()` added, and the library directories are listed again.
- **The hooks stay in pairs.** Once `:pre_test_build` has run, `:post_test_build` always runs, also when an entry names nothing or `test:pattern[x]` matches no test. The release's pair does the same.
- **The second hook never hides why the build stopped.** `ceedling test:test_ura`, where a `:post_test_build` tool prints the results file, still ends with `Found no file`. The tool's own failure is logged ahead of it. Where nothing else went wrong, a failed hook stops Ceedling, as today.
- **Nothing tested, nothing replaced.** `test:pattern[x]` with no match leaves the last JUnit report as it was. `TestInvoker#ran?` says whether the last build got as far as its tests, and `report_tests_log_factory` keeps the earlier record where it didn't. `each_test_with_sources` then gives no test, in place of an error on `nil`.

### `Collectinator`

`lib/ceedling/paths/collectinator.rb`, a DIY object. It composes `configurator_builder`, `configurator_paths_validator`, `file_path_collection_utils`, `file_wrapper` and `loginator`. A `Monitor` guards every method, since build threads read.

| Method | Answer |
| --- | --- |
| `configure( flattened, config )` | Keeps the flattened configuration, and gives each collection's name its `CollectedList`. `Configurator#build` merges these into the configuration, so the constants, the accessors and `project_config_hash` all hold the same objects |
| `build( family ) { … }` | One build runs inside the block. It starts with no set. Its set is frozen from `point` until `settle`, or until the block ends |
| `settle` | The build has used its lists. The invoker calls it ahead of the second hook |
| `point` | Makes, checks and freezes the running build's set. Then it runs what `when_collected` was given |
| `when_collected { … }` | `Setupinator` gives it the call that writes the map of build roots. `FilePathUtils` does that, and is made from `Configurator`, which is made from `Collectinator`. So `Collectinator` can't hold it |
| `list( key )` | The running build's list, or the preview's before its point |
| `confirm_entries` | Stops on an entry that names nothing, for `ceedling check` and the `cppcheck:` tasks, which run no build |
| `library_directories( paths )` | The directories for `-L` ("Library directories", below) |
| `preview( family, report: false )` | A set made ahead of a build. It is kept until something may have written files. Listing tasks pass `report: true`, which makes it afresh and logs the warnings |
| `refresh` | Drops the kept preview |
| `edit( key ) { \|list\| … }`, `redefine( key, value )`, `redefine( key ) { \|list\| … }` | A plugin's change, kept and made again on each later set ("Edits", below) |
| `add( key ) { \|configuration\| … }` | A plugin's own collection, such as cppcheck's suppressions |
| `entries_from( plugin, entries )`, `contributor( entry )` | A plugin's path entries, and which plugin gave one |

**Making a set** runs the steps `ConfiguratorSetup#build_project_collections` runs today, in today's order, on a copy of the flattened configuration whose lists are copies too. A plugin that appends to `PATHS_LIBRARIES` therefore changes the link and no collection, as today. `ConfiguratorBuilder` keeps the steps. `CollectionIndexes` stays as it is, and makes each index again when the set has changed. `FileFinder#test_files_by_name`, which remembers the first list it sees, looks at the list again in each build.

### `CollectedList`, what a constant holds

Every collection becomes a `PathList`, and so does each `COLLECTION_PATHS_<NAME>` that a list of the project's own under `:paths` makes. Today 7 of the 25 are, and the other 18 are Arrays: every `COLLECTION_PATHS_*`, `COLLECTION_ALL_SUPPORT`, the mirror and build roots, and the two lists of extra link objects.

`CollectedList` is a subclass of `PathList`, in `lib/ceedling/paths/collected_list.rb`, that holds no files of its own. `PathList` reads its storage in one private method, `held`. `CollectedList` overrides it to ask `Collectinator` for the running build's list. So each method P0 gave `PathList` works unchanged, `join`, `to_s`, `ext` and `inspect` among them.

- **Why not an Array that fills itself.** Ruby reads an Array's storage without calling a method, so `[*list]` of an unfilled one is empty. `timing`'s table shows 13 operations that fail (`timing/trial/lazy_checks.md`).
- **Why not a stand-in object.** A `BasicObject` in front of an Array isn't an Array to `case`, can't be a hash key, and can't be written by `Marshal`.
- **Copies are ordinary.** `dup`, `+`, `-`, `select` and the rest give a plain `PathList`. `clone` of a frozen one stays frozen.
- **Two Array edits stay.** `PathList` gains `replace` and `uniq!`, since plugins copied from Ceedling's own use them on path lists: `COLLECTION_PATHS_INCLUDE.concat( [dir] ).uniq!`.
- **A tool's `${1}` repeats for a `PathList` as for an Array.** `-I${1}` with `COLLECTION_PATHS_INCLUDE` gives `-Ia -Ib` today, and must still. `ToolExecutor#expandify_element` takes both.
- **Hooks still receive Arrays.** `arg_hash[:search_paths]` is an Array today. `TestSearchPaths`, `TestBuildExecutor`'s four framework search paths, `ReleaseBuildPlanner`, gcov and Bullseye take `.to_a` of a path list before they add to it. `TestBuildExecutor#rejection_record` subtracts a list that can hold nil, which only an Array allows.

### Edits by a plugin

1.3.0 already tells plugin authors to call `redefine_element` in `setup`. It keeps working.

| A plugin's change | After P1b |
| --- | --- |
| `redefine_element( :collection_all_tests, COLLECTION_ALL_TESTS.reject { … } )`, or the same by `replace_flattened_config`, ahead of the point | Kept as a change: files it took out stay out, files it put in stay in |
| `COLLECTION_ALL_SOURCE << 'extra/x.c'`, `concat`, `replace`, ahead of the point | The same |
| `redefine_element( :collection_all_tests ) { \|tests\| tests.reject { … } }` | New. The block runs on each set as it is made, so it also filters a file that a hook writes later |
| Any of these while a build runs, after its point, as in `:pre_test` or `:pre_test_compile_execute` | Stops, naming the collection and the hooks to use instead. Today it changes what reports see and not what is built |
| Any of these between two builds, as in `:post_test_build` or a task of the plugin's own | Kept, for each later build |
| A value equal to what the collection holds, as when a plugin hands the whole configuration back to `replace_flattened_config` | No change, so nothing stops |

`Collectinator` replays changes in the order the plugins made them. A renamed file keeps its place in the list.

- **A file that came since takes its own place,** after the file it follows in Ceedling's list. So a directory that a plugin appends stays last, and one it puts first stays first. The first build then has the second's command lines. Without this, `-Isrc -Iown -Isrc/gen` became `-Isrc -Isrc/gen -Iown` on the second run, and a test read another `size.h` (`verify`, finding 3).
- **A list says which files went, and not why.** A plugin that gives a list without the slow tests can't leave out a slow test that a hook writes later. The block can, so the docs for plugin authors show the block first.

### Plugin entries

`Plugin#path_entries` returns `{ paths: { include: […] }, files: { include: […] } }`, in configuration's own shape. `Setupinator` asks each enabled plugin once, after every plugin's `setup`, so the entries arrive at load and expand at each set. An entry may name a directory that a fetch has yet to make.

- **A plugin's entries are collected apart from the project's,** then appended in the configured order of plugins. So a project's own `-:third_party/**` under `:paths` doesn't take out a dependency kept there, as today. `:files` subtractions still apply to every file, as today.
- **The build root's rule doesn't apply to them.** Collection leaves out the directories Ceedling and its plugins create below the build root. A dependency kept in `build/dependencies/x` lies in one, and must still be found, as today.
- **The project's own files come first.** With `:files: { :source: [extra/x.c] }` and a dependency that has an `x.c`, `test:x` uses `extra/x.c`, as today. Without this the dependency's file was chosen, and a passing test failed (`REPORT_timing.md`, project A).
- **What they add.** Headers join `COLLECTION_ALL_HEADERS`. Header directories join every path list they join today. `COLLECTION_PATHS_RELEASE_TOOLCHAIN_INCLUDE` gains the header directories and then the `:source` directories of each dependency, in their configured order, as today. A release tool that gives that list to `-isystem` relies on both (project C, and `review`, finding 7). Sources join `COLLECTION_ALL_SOURCE`, the release's input and the tests' input. A test file or a file that the project's `-:` entry names is left out of each.
- **Each entry remembers its plugin,** for messages and, later, for coverage scope.

**The Dependencies plugin** gives its directories this way. `add_headers_and_sources`, its two callers after fetch and build, the call at Rake load, `INCLUDE_COLLECTIONS`, `SOURCE_COLLECTIONS`, `replace_added`, `add_missing`, `source_files` and the dead `Dependencies#config` all go.

| A dependency's setting | Its entries |
| --- | --- |
| `:artifacts` ↳ `:includes`, a directory or a glob | `:paths` ↳ `:include` and `:release_toolchain_include`, joined to the artifact path |
| `:artifacts` ↳ `:includes`, a header | its directory under the same two, and itself under `:files` ↳ `:include` |
| `:artifacts` ↳ `:source` | `:sources`, a third key beside `:paths` and `:files`, for plugins alone. Its directories' `.c` files join the project's sources, and the wider path lists gain the directories. It is no `:paths` ↳ `:source` entry, which would also bring `.s` files into the release, have cppcheck analyze the dependency, and make it a mirror root. No search path of a test or release compile gains it, as today ("Settled points") |

`PATHS_LIBRARIES`, `LIBRARIES_SYSTEM` and `LIBRARIES_LINK_FILES` stay as they are for P5. The library directories are no `:paths` entry. Every test compile searches `:paths` ↳ `:libraries` with `-I`, so a dependency with a `string.h` beside its library would stop a project that passes today (`review`, finding 2). `COLLECTION_PATHS_DEPS` and `COLLECTION_DEFINES_DEPS` stay for P8. FFF's support directory becomes an entry.

### Entries that name nothing

Today a misspelled entry stops the load. So does a correct entry for a directory that a fetch or hook has yet to make. P1b makes the check at the collection point, where both have run.

| `:paths: :test: [tset/**]` | Today | After P1b |
| --- | --- | --- |
| `ceedling test:all` | stops at load, exit 1 | stops at the collection point, exit 1 |
| `ceedling check`, `cppcheck:all` | stops at load, exit 1 | stops once the plugins are loaded, exit 1 |
| `ceedling files:test`, `paths:test` | stops at load | lists what is there, with a WARNING for the entry |
| `ceedling clean`, `module:create`, `summary`, `help`, `environment`, `dumpconfig` | stops at load, or exits 1 after its output | runs, exit 0 |

- **`check` runs no hook and no fetch.** So it stops on a correct entry whose directory one of them has yet to make, as it does today, and its message says so. A project that has such an entry runs `check` after a build.
- **Only an entry that names nothing as Ceedling loads can stop a build.** Ceedling notes those at load, without a word, and looks at them again at each point. An entry whose directory is there at load isn't misspelled. So a hook may clear `gen/` after the tests, and the release goes on, as today (`review`, finding 4). An entry found once in a run is settled for the run.
- **Only the project's own entries count.** What a plugin appends to `PATHS_LIBRARIES` may name a directory that some machines lack, and the linker passes over it, as today (`review`, finding 3).
- **The form of an entry is still checked at load:** one that is no path, holds quotes, or names a file under `:paths`.
- **A glob whose base doesn't exist gives no directory,** so the base itself no longer stands in for it.
- **`-:` entries that leave out nothing** warn at the point, so one for a file not fetched yet is quiet on the first build.
- **Each warning is logged once in a run,** whichever build meets it first.

### Single-file tasks

Ten Rake rules look a file up by name before any task runs: `test:`, `gen:mocks:`, `gen:test_runner:`, `gcov:`, `bullseye:`, `sanitize:`, `valgrind:`, `release:compile:`, `release:assemble:` and `cppcheck:`. Each rule now matches the name's pattern alone. Its body does this:

1. Look the name up in the preview. Two matches stop at once, with today's message.
2. Run `:prepare`, then the build, passing a lambda for the file.
3. The invoker calls the lambda after the point. It looks the name up in the build's set, which decides. No match stops there, with today's message.

`test:pattern`, `test:path`, and their gcov, Bullseye, sanitize and valgrind copies choose their tests the same way. With no match they log today's message and build nothing, between the two hooks. `cppcheck:<file>` runs no build, so it looks in the preview, after `cppcheck_deps`.

`setup_and_invoke( tests: )` takes a list, as now, or a lambda. A plugin's own task that passes `COLLECTION_ALL_TESTS` needs no edit, since the constant answers with the build's set by the time it is read.

### `TEST_INCLUDE_PATH()` headers

Stage 2 adds each test's `TEST_INCLUDE_PATH()` headers to `collection_all_headers` today, which a frozen list refuses. They go in a list of their own. `Configurator#searched_headers` gives that list, which starts with the collection, and gives the collection itself until stage 2 fills it. Three lookups read it in place of `collection_all_headers`: `FileFinder#find_header_input_for_mock` (`file_finder.rb:43`), `FileFinder#find_header_file` (`:280`) and `IncludePathinator#prioritized_header_files` (`include_pathinator.rb:109`). `augment_environment_header_files` fills it, and the `@configured_headers` snapshot goes.

### Library directories

`LibraryResolver#search_directories` reads `PATHS_LIBRARIES`, as today. A plugin or a user's `.rake` file may append to it at any time up to the link, and the Dependencies plugin does.

- **The project's own entries** are collected as the library collection is, so a glob such as `./**` no longer gives `-L` the directories below the build root.
- **What a plugin appends** is collected as written, so a dependency kept in `build/dependencies` is still found.
- **The order is `PATHS_LIBRARIES`'s own.** A plugin that puts its directory first by `unshift` links its library, and a `-:` entry that it adds still takes a directory out, as today.

`Collectinator#library_directories` collects the list whole, as today. Then it drops each directory below the build root that only the project's own entries give. It lists the directories afresh in each build. The list isn't frozen. Freezing it stopped `test:a release` where a plugin names a directory in `pre_release_build` (`review`, finding 5).

### The shell-operator check

Ceedling puts each path in double quotes. A few characters still mean something to the shell there, and a path that holds one breaks the build today with the tool's own error. `ShellQuoting.operators( text, windows: )` gives those in a path, skipping Ruby expansions as `scannable` does. Configuration asks it once for each `:paths` and `:files` entry that adds something, as written. A `-:` entry reaches no command, so `-:src/$RECYCLE.BIN` gets no warning. It also asks for the build root, `:cmock` ↳ `:mock_path` and `:release_build` ↳ `:output`. Plugin entries are asked where `Setupinator` takes them.

| Host | Operators |
| --- | --- |
| Linux and macOS | `"`, `` ` ``, and `$` ahead of a letter, a digit, `_`, `{`, `(` or one of `@*#?$!-` |
| Windows | `"`, and `%` where a second `%` closes a name, as in `%OS%` |

- **A `$` or `%` alone is text.** `a$` and `a%2Fb` build today, so neither warns.
- **The project root isn't asked.** Commands name its files by relative paths, so `a$b` and `a"b` build there today.
- **A `\` in the project root's own path stops the load,** on Linux and macOS. Collection reads it as `/` and finds no file. Today `test:all` in `~/work/a\b` runs no test and exits 0.

## P1b: the changes, in commits

On the same branch, behind P1a's commits. The rules of P1a's table hold here too.

| # | Commit | Files | Red first |
| --- | --- | --- | --- |
| B1 | **Pins and red specs.** No code in `lib/` changes | `spec/system/command_hooks_spec.rb`, `spec/system/custom_plugin_collections_spec.rb` (new), `spec/system/dependencies_deployment_spec.rb`, `spec/integration/configurator_validation_spec.rb`, rows `COL-010` to `COL-015`, `CLI-012` to `CLI-015` | See "P1b: tests" |
| B2 | **`PathList` can hold another's files.** `held`, `replace`, `uniq!`. A tool's `${1}` repeats for a `PathList`. Hooks' argument lists are made with `to_a` | `path_list.rb`, `tool_executor.rb`, `test_search_paths.rb`, `test_build_executor.rb`, `release_build_planner.rb`, `gcov.rb`, `bullseye.rb`, `library_resolver.rb`, and their unit specs | The new `PathList` groups, seen failing before the code is written |
| B3 | **`Collectinator` and `CollectedList`.** Every collection comes from it. It makes one set for the run, at the first read, and changes it in place, so no build changes yet | `collectinator.rb`, `collected_list.rb`, `objects.yml`, `configurator.rb`, `configurator_setup.rb`, `configurator_builder.rb`, `setupinator.rb`, `file_finder.rb`, `file_path_utils.rb`, `include_pathinator.rb`, `library_resolver.rb`, `cppcheck.rb` | `collectinator_spec.rb` in both tiers, `collected_list_spec.rb` |
| B4 | **The collection point moves after the hook,** and each build gets its own set. `:post_test_build` and `:post_release_build` always follow their first hook. The tasks that choose tests, and the ten rules | `collectinator.rb`, `file_finder.rb`, `test_invoker.rb`, `release_invoker.rb`, `plugin_manager.rb`, `rakefile.rb`, `tasks_tests.rake`, `rules_tests.rake`, `rules_tests_generate.rake`, `rules_release.rake`, `tasks_filesystem.rake`, `report_tests_log_factory.rb`, the `.rake` files of gcov, Bullseye, sanitize, valgrind and cppcheck | The hook, single-file and custom-plugin examples go green |
| B5 | **Entries that name nothing** are checked at the point, by `ceedling check` and by the `cppcheck:` tasks. Listing tasks warn | `bin/cli_handler.rb`, `bin/app_cfg.rb`, `rakefile.rb`, `cppcheck.rake`, `configurator_paths_validator.rb`, `configurator_setup.rb`, `collectinator.rb`, `file_path_collection_utils.rb`, `build_root_policy.rb` | `hook_dir`'s example, and the listing examples |
| B6 | **Plugin entries** | `plugin.rb`, `setupinator.rb`, `collectinator.rb`, `dependencies.rb`, `dependencies.rake`, `dependency_spec.rb`, `fff.rb`, and their specs | The first-build examples for a fetched dependency |
| B7 | **The shell-operator check** | `shell_quoting.rb`, `configurator.rb`, `build_root_policy.rb` for the `\` in the project root | `shell_quoting_spec.rb`, `configurator_spec.rb`, `build_root_policy_spec.rb` |
| B8 | **Developer docs** | See "Docs and Changelog" | None |
| Last | **User docs,** for both halves, uncommitted until the maintainer has reviewed them | The same | None |

B3 changes no timing, on purpose. Every spec and trial must then give today's results with the new classes in place, so a fault in them shows before the timing moves. Its set isn't frozen, since today's Dependencies plugin changes collections after each fetch until B6 converts it. I ran the state after B3, and the state after B5 with today's Dependencies plugin. `review`'s projects `d1`, `b1`, `b2`, `b9` and `b10` gave today's results in the first. In the second, `d1`, `b1`, `b2` and `b3` differed only as P1b means them to (`out/review-b3/`, `out/review-b4/`).

## P1b: the checklist

### Code that writes a collection after it is built

| Site, at 5de7bdd2 | Conversion |
| --- | --- |
| `includes/include_pathinator.rb:136`, `redefine_element( :collection_all_headers )` | `IncludePathinator`'s own list. `:44`, `:117` and `:135`, the `@configured_headers` snapshot, go |
| `plugins/cppcheck/lib/cppcheck.rb:35`, `replace_flattened_config` in `setup` | `Collectinator#add( :collection_all_cppcheck )`, which keeps the result of `revise_filelist` and leaves out the build directory. Its warning drops the `LogLabels::WARNING` it passes with COMPLAIN (`:267`) |
| `plugins/dependencies/dependencies.rake:98-103`, `PATHS_LIBRARIES`, `LIBRARIES_SYSTEM`, `LIBRARIES_LINK_FILES` | Unchanged, for P5. `Collectinator` works from a copy of `:paths`, so the edit reaches no collection, as today |
| `plugins/dependencies/lib/dependencies.rb:147-159`, `:325-368`, called from `dependencies.rake:106` and at `:80` and `:86` | `path_entries`, and `Collectinator#refresh` at `:80` and `:86` |
| `plugins/dependencies/lib/dependencies.rb:57-58`, no caller | Removed |
| `plugins/dependencies/lib/dependencies.rb:272-273`, `COLLECTION_PATHS_DEPS`, `COLLECTION_DEFINES_DEPS` | Unchanged. They are the plugin's own lists, and P8's to change |
| `config/configurator.rb:78-81`, `replace_flattened_config` rebuilds every constant | It hands each collection among its values to `Collectinator#redefine`, as `redefine_element` does, and merges the rest. So the change counts and the constant keeps its one object |
| `config/configurator.rb:457`, `redefine_element` | Takes a block, and hands a collection's change to `Collectinator` |

### Code that reads one before its build's hook

| Site | Reads |
| --- | --- |
| `filesystem/file_finder.rb:86-88`, from the rules in `rules_tests.rake:17`, `rules_tests_generate.rake:29` and `:44`, `gcov.rake:91`, `bullseye.rake:91`, `sanitize.rake:98`, `valgrind.rake:99` | The preview in the rule's body, then the build's set in the lambda |
| `filesystem/file_finder.rb:283-289`, from `rules_release.rake:29` and `:41` | The same, with the release's set |
| The same, from `cppcheck.rake:44` | The preview, after `cppcheck_deps`, which calls `confirm_entries` |
| `tasks_tests.rake:18`, `:33`, `tasks_tests_generate.rake:23`, `:42`, `gcov.rake:30`, `:122`, `bullseye.rake:34`, `:107`, `sanitize.rake:44`, `valgrind.rake:45`: `COLLECTION_ALL_TESTS` passed whole | No edit. The constant answers with the build's set when the invoker reads it |
| `tasks_tests.rake:40`, `:53`, `gcov.rake:58`, `:73`, `bullseye.rake:58`, `:73`, `sanitize.rake:64`, `:79`, `valgrind.rake:65`, `:80`: the `pattern` and `path` tasks | The choice moves into a lambda |
| `tasks_filesystem.rake:86`, `:105`, `cppcheck.rake:53`, and `dependencies.rake:127` in B6 | `preview( report: true )` |
| `report_tests_stdout_plugin.rb:69`, `report_tests_log_factory.rb:79-82`, `module_generator_options.rb:113-117`, `module_generator_project.rb:14`, `:31` | No edit. The constants answer with the preview |
| `filesystem/file_path_utils.rb:239-257`, from `setupinator.rb:208`: the build roots | Called at each point. The cache compares text, not the object |
| `filesystem/file_finder.rb:395-397`, the remembered names of tests | Kept with the set |

Every other reader the survey lists runs after the point and needs no edit.

### Checks that run as Ceedling loads

| Site | Conversion |
| --- | --- |
| `configurator_paths_validator.rb:30` (missing path), `:124` (no directories), `:169` (no files) | At the point, one message for all of them |
| `:65`, `validate_filepath_simple`, for `:cmock` ↳ `:unity_helper_path` and `:plugins` ↳ `:load_paths` | Unchanged, at load. A plugin's load path must exist to load it |
| `:106-107` (an entry's form), `:117` (a file under `:paths`) | Unchanged, at load. `:117` reads the disk, so a file that a hook makes gets the same warning at the point |
| `:141` (a `-:` entry that leaves out nothing), `:159` (a directory under `:files`) | At the point. So is the same warning for a listing task |
| `build_root_policy.rb:50` (an entry in the build root) | Unchanged, at load. It reads no directory |
| `configurator_builder.rb:204` (two roots with one short name) | With the build roots, at the point. P3 replaces it |
| `configurator_builder.rb:512-513` (test files among the sources) | At the point, once in a run |

### Specs

**Four classes gain a dependency:** `Configurator`, `TestInvoker` and `ReleaseInvoker` take `collectinator`, and `LibraryResolver` takes `collectinator`. Every spec that builds one must pass it. So on the prototype about 350 examples fail, two thirds of them units. With the four arguments supplied (`trials/mine/shim/`), 74 units and 8 of integration are left. Every one of the 82 is in the rows below the first.

| Spec | Change |
| --- | --- |
| The specs and helpers that build one of the four: `configurator_spec.rb`, `test_invoker_spec.rb`, `release_invoker_spec.rb`, `library_resolver_spec.rb`, `generator_test_results_spec.rb` (both tiers), `generator_test_results_sanity_checker_spec.rb`, `preprocessing_transient_io_retry_spec.rb`, `test_build_parallel_barrier_spec.rb`, and under `spec/support/integration/` `spec_integration_helper.rb`, `configurator_integration_helper.rb`, `partial_files_harness.rb` and `test_includes_harness.rb` | Each passes the new dependency, and no expected value changes. The four helpers mend most of integration |
| `file_finder_spec.rb:64-84`, `:116-225`, `partials_module_resolution_spec.rb:87-136`, `include_pathinator_spec.rb:89`, `:123`, `:151-233`, `:457`, `:461` | The `Configurator` double answers `searched_headers`, and takes its reset |
| `setupinator_spec.rb:16`, `:49`, `:58` | Plugins' entries are asked for after `setup` |
| `plugins/report_tests_log_factory_spec.rb:133-154` | The plugin gets a `TestInvoker` double that answers `ran?` with true. New examples answer false |
| `configurator_setup_spec.rb:353`, `:365` | What is checked at load is the form of an entry |
| `configurator_setup_spec.rb:798`, `configurator_spec.rb:968`, `:981` | Collections leave the sequence |
| `configurator_builder_spec.rb:27`, `:33`, `:285` and on | The builder keeps its steps, so the examples stay. Each stub that gives an Array gives a `PathList` |
| `configurator_builder_spec.rb:476-502` | Constants and accessors: a `CollectedList` is published once and never replaced |
| `configurator_spec.rb:990-1014` | `redefine_element` with a block, and for a collection |
| `configurator_pipeline_spec.rb:22`, `:48`, `:165`, `configurator_validation_spec.rb:51`, `:65`, `:85`, `:93` | The missing-entry errors come at the point, with the new text |
| `configurator_paths_validator_spec.rb:61`, `:136`, `:228`, `:247` | The same |
| `file_path_collection_utils_spec.rb:131` (unit) | Flips: a `/**` entry whose directory has no subdirectory gives its directory, and one whose directory is missing gives none |
| `library_resolver_spec.rb:99-138` (unit), `:49` (integration) | `stub_const( PATHS_LIBRARIES )` stays, and the `Collectinator` double gives the directories |
| `include_pathinator_spec.rb:286-398` | The added headers' own list. `:376` and `:386` go with the snapshot and `redefine_element` |
| `spec/system/bracket_path_handling_spec.rb:91`, `:125`, `:167` | They expect no `yielded no directories`, text that P1b removes, so they would pass whatever Ceedling says. They expect none of the new message |
| `dependencies_spec.rb:299-369` | The examples move to what `path_entries` gives, and `:326` still pins that no compiler searches a source directory |
| `dependencies_spec.rb:111-183`, `:427-464` | The plugin's `Collectinator` double takes `refresh` after a fetch and a build |
| `dependency_spec_spec.rb:124-168` | An include or source glob is an entry, as written |
| `dependencies_plugin_spec.rb:60`, `:288`, `cppcheck_spec.rb:331-403`, `path_scenario_harness.rb:99-152`, `test_includes_harness.rb:101-125`, `test_naming_spec.rb:93-151` | Collections come from `Collectinator`, whose point the harness sets |

## P1b: tests

### Specs commit B1 adds

Each runs on `next_version` first.

- **Red.** `command_hooks_spec.rb`: a `:pre_build`, a `:pre_test_build` and a `:pre_release_build` hook each write a source or a test. The first build compiles it.
- **Red.** `command_hooks_spec.rb`: `:include: [gen]` names a directory that a `:pre_build` hook makes. The build passes.
- **Red.** `custom_plugin_collections_spec.rb`: a plugin's `pre_test_build` writes `test_gen.c`, and `ceedling test:test_gen` builds it.
- **Pin.** The same file: a plugin calls `redefine_element` in `setup` to leave out a test, and appends a source with `<<` in its `.rake` file. Both hold, alone and with the Dependencies plugin.
- **Pin.** The same file: a plugin's own task passes `COLLECTION_ALL_TESTS` to `setup_and_invoke`, and a tool argument reads `${1}` from `COLLECTION_PATHS_INCLUDE`. The command line is as today.
- **Red.** `dependencies_deployment_spec.rb`: a dependency whose build makes a header two directories down. The first build's compile lines are the second's.
- **Pin.** `dependencies_deployment_spec.rb`: a dependency with a `string.h` of its own in its `:source` directory, beside a project source that includes `<string.h>`. The build passes, since that directory is on no search path.
- **Pin.** `dependencies_deployment_spec.rb`: `timing`'s projects A, B and C. A project's own `x.c` is chosen over a dependency's. `-:third/x` under `:paths` leaves the dependency's files in the release. A release tool gets the dependency's header and source directories from `COLLECTION_PATHS_RELEASE_TOOLCHAIN_INCLUDE`. No example today has any of the three.
- **Pin.** The same file: a dependency with a `string.h` beside its static library. `test:all` passes, since no compile searches that directory.
- **Pin.** The same file: a plugin's `setup` reads a collection, and a dependency's source must still be fetched. The first build passes.
- **Pin.** `custom_plugin_collections_spec.rb`, with two builds in one command: `test:a test:b` and `test:all gcov:all` where `pre_test_build` changes a collection, and `test:a release` where `pre_release_build` appends to `PATHS_LIBRARIES`. All pass.
- **Pin.** The same file: a plugin that logs each hook. `test:pattern[x]` with no match logs no hook without its pair.
- **Pin.** The same file: `pre_test_build` narrows the tests and `post_test_build` puts them back. `gcov:all test:all` passes, and the second build runs every test.
- **Pin.** The same file: a plugin puts a library directory first by `PATHS_LIBRARIES.unshift`. The release links that one.
- **Pin.** `command_hooks_spec.rb`: a `:post_test_build` tool that fails without results. `test:nosuch` still says `Found no file`.
- **Red.** `custom_plugin_collections_spec.rb`: `test:test_a test:test_b`, where the second build's hook makes a link to a source that is listed already. `test_b` finds it on the first run.
- **Pin.** `report_and_tooling_plugins_spec.rb`: `test:all` with the JUnit report, then `test:pattern[nosuch]`. The report still holds every test.
- **Pin.** `configurator_validation_spec.rb`: with a misspelled `:test` entry, `test:all`, `check` and `cppcheck:all` each exit 1.
- **Pin.** `command_hooks_spec.rb`: a `:post_test_build` hook removes a directory that `:include` names. `test:all release` passes.
- **Pin.** `custom_plugin_collections_spec.rb`: a `.rake` file appends a library directory that doesn't exist to `PATHS_LIBRARIES`. `test:all release` passes. And a plugin leaves out a test by `replace_flattened_config` in `setup`.

### New unit and integration specs

- **`spec/units/paths/collectinator_spec.rb`,** over `InMemoryFileWrapper`. The table "When a list is made", row by row. A plugin's change, replayed: a filter, an append, a rename, a block, two plugins in order, a file that a hook removes. Any change after the point raises, and one after the build doesn't. The order of lists made. Two builds of one family, where a file appears between them. `library_directories`, for the project's own entries and a plugin's.
- **`spec/units/paths/collected_list_spec.rb`.** Every public method of `PathList` gives the same answer through a `CollectedList`, by a loop over `PathList.public_instance_methods( false )`, so a method added later can't be missed. Also `Marshal`, YAML, `case`, `==` and use as a hash key.
- **`spec/integration/paths/collectinator_spec.rb`,** on a real tree. The collection examples of `file_path_collection_utils_spec.rb` run once more through `Collectinator`, with the project's own container. Each bundled plugin is loaded, and none sets the point before `:pre_test_build`.
- **`shell_quoting_spec.rb`:** `operators`, each row of its table, on both hosts.

### Retained fuzz

- `collectinator_spec.rb`: random entries over a small in-memory tree, with a random hook that writes, removes and renames files. The set must equal a plain reference's, and the preview must equal the set when no hook runs.
- `collectinator_spec.rb`: random plugin changes, replayed, against a list edited directly.
- `shell_quoting_spec.rb`: `operators`, against a reference scan.

Each group is written in the commit that adds its code: the first in B3, the second in B6, and `operators` in B7. B4 adds the random hooks to the first, since a hook counts from there on. Stress and mutation runs are in "Fuzz, stress and mutation".

### Old against new

These compare the branch with unchanged `next_version`, in the container, by `p1/trial_here.sh`:

| Script | Projects | What may differ |
| --- | --- | --- |
| `plugin_cases.rb` | 45 plugins | 24 the same. The other 21 as `out/final/t/plugins.txt` holds them: a hook's file found on the first run, or a change after the point refused |
| `more_cases.rb` | 57 harder cases | 38 the same. The other 19 as `out/final/t/more.txt` holds them |
| `missing_entries.rb` | 64 kinds of entry | No exit code. The messages are the new ones |
| `single_file_tasks.rb` | Each rule, with a hook and a dependency | As `out/final/t/single.txt` |
| `random_projects.rb` | 1,000 random projects | Only what "Today, and after" names. Its planted fault must be caught |
| `entries_here.sh` | The catalog's projects | As `out/point2-entries/` |
| `review_here.sh` | `review`'s projects, `b1.rb` to `b6.rb` and `c1.rb` | As `out/review1/` |
| `verify_here.sh` | `verify`'s projects, `v1.rb` to `v8.rb`, and random ones with hooks, links and plugins, by `random_here.sh` | As `out/both/r2/verify/` and `out/both/r2/random/`. Of 320 random projects with both halves, 316 give what one half alone gave. The other 4 hold a link to a test, and are as this plan says. The two planted faults must be caught |

### Contract rows

Each row records today's result first and carries a target, which the commit that meets it moves to the current column.

| Row | Project |
| --- | --- |
| `COL-010` | A plugin's `:pre_test_build` writes a source and its test. `test:all`, twice |
| `COL-011` | A plugin's `:pre_release_build` writes a source. `test:all release`, once |
| `COL-012` | `:include: [gen]`, which a hook makes |
| `COL-013` | `:test: [test/**, tset/**]`, misspelled |
| `COL-014` | `./**` under `:libraries`, with a build directory. No `-L` names it |
| `COL-015` | An entry that holds `$`, and a second that holds `` ` ``. Linux and macOS |
| `CLI-012` | `test:test_gen`, which a hook writes |
| `CLI-013` | A name two test files share stops before any hook runs |
| `CLI-014` | `release:compile:gen.c`, which a hook writes |
| `CLI-015` | `files:test` and `paths:include` with an entry that names nothing |

- **Changed:** `GEN-050` and `COL-009` only if a message moves from load to the point within `stages`. The build decides by running them.
- **`CLI-001` to `CLI-011`, `LINK-022`, `GEN-040` and `GEN-041` must not change.** They run the single-file and listing tasks.
- The Dependencies examples are system specs, since a row fetches nothing.

## P1b: plugins

- **Dependencies, cppcheck and FFF** change as "Plugin entries" and the checklist say.
- **gcov, Bullseye, sanitize and valgrind** change only in the tasks that choose tests and in the lists they give to hooks.
- **A user's plugin** keeps working if it reads collections, or changes them by the end of its `pre_build`, `pre_test_build` or `pre_release_build`. These differ:

| A user's plugin | Today | After P1b | Edit |
| --- | --- | --- | --- |
| Changes a collection while a build runs, as in `pre_test` | Reports see the change, and so does a tool whose `:arguments` name the collection. The files to build stay as they were | The build stops, naming the file and line | Move it to `setup` or `pre_test_build` |
| Has a `post_test_build`, or a `:post_test_build` command hook, that needs results | Isn't called where `test:pattern[x]` or `test:<name>` finds no test | Is called, since `pre_test_build` was | Do nothing where there are no results |
| Gives `redefine_element` a list without the slow tests in `setup`, and a hook writes another | The first build doesn't know the new test. The second leaves it out | The first build runs it, and the second leaves it out | `redefine_element( :collection_all_tests ) { \|tests\| tests.reject { … } }` |
| `COLLECTION_PATHS_INCLUDE.is_a?( Array )`, or an Array's method that `PathList` lacks, such as `&` or `push` | Works | False, or Ruby's `undefined method` | `COLLECTION_PATHS_INCLUDE.to_a` |
| Edits the Array it got from `COLLECTION_PATHS_INCLUDE.to_a` | Changes the collection | Changes the copy | `redefine_element` |
| Reads `COLLECTION_ALL_HEADERS` in a hook after the point | Holds headers found by `TEST_INCLUDE_PATH()` | Holds the project's own | None. The compile hook's `search_paths` name the directories |
| A `.rake` task reads `t.source` of a `test:<name>` task | The test's path | `nil` | `@ceedling[:file_finder].find_test_file_from_name( … )` |

P0's entry in BreakingChanges covers the rows on `is_a?( Array )` and `to_a` for the seven file lists. P1b extends its table to all 25.

## P1b: risks

- **A plugin that changes a list late.** It stops now. The message names its file, its line and where to move the change. Nobody has sent us such a plugin, so tests can't find one.
- **The preview and the build's set can disagree.** A hook can add or remove a file in between. The set always decides.
- **A misspelled task name runs the fetch and the hooks first.** `ceedling test:test_ura` fetches dependencies before it says that no such test exists. That costs time once, on a clean checkout.
- **A missing entry is reported later.** A misspelled entry stops the build after the fetch and the hooks, where it stopped at load. The exit code is the same.
- **A hook that empties a test directory now leaves a green build.** Today `test:all` stops on the first test that is gone. After P1b it runs no test and exits 0, since the entry named a directory as Ceedling loaded. Stopping there would also stop a project whose hook clears a directory on purpose (`review`, finding 4).
- **25 objects stand for lists.** A method added to `PathList` that reads its storage by another way than `held` would answer from an empty list. The loop over `PathList`'s methods catches it.

## The tiers

The finished branch runs all of these.

- **Contract rows.** Each new row records `next_version`'s result first, and the commit that changes the result records the new one. Linux records in the container and macOS on this machine. The Windows results come from the first CI run, so **the PR's first CI run is red by design**: its new rows have no Windows recording. No row that exists today may change, but `GEN-050` and `COL-009` as P1b says.
- **System specs.** A cloud session runs the whole tier on Linux. These come first:
  - For P1a: `path_handling_probes_spec.rb`, `mixin_ordering_spec.rb`, `special_path_characters_spec.rb`, `short_build_paths_spec.rb`, `delta_builds_spec.rb`, `build_output_mirroring_spec.rb`
  - For P1b: `command_hooks_spec.rb`, `custom_plugin_collections_spec.rb`, `dependencies_deployment_spec.rb`, `cppcheck_deployment_spec.rb`, `gcov_deployment_spec.rb`, `plugin_delta_builds_spec.rb`, `sanitize_deployment_spec.rb`, `valgrind_deployment_spec.rb`
- **macOS.** P1a's letter case, link and launcher examples, the trials, and the units, on this Mac's own volume and on a case-sensitive disk image. A spec that forgets to say whether names fold passes on one of the two.
- **Bullseye.** `bullseye_deployment_spec.rb` runs on this machine, in its own Linux image. Its key file is never printed or copied.
- **Load order.** Each changed spec file runs alone, and the units run in another order, by `phase4/m3/suites.rb`.
- **Windows mode.** The changed unit specs run with `phase4/m3/winload.rb`.
- **Ruby 3.0.** The units and the changed integration specs.

## Fuzz, stress and mutation

Three kinds of test look for what hand-written examples miss. They differ in when they run and in what is kept:

| | Retained fuzz | Stress | Mutation |
| --- | --- | --- | --- |
| What it does | Gives the code random inputs, and checks a rule that must hold for all of them | The same groups with far more inputs | Changes the code in one small way at a time, and looks for a change that no unit spec notices |
| Written or run | Written in the same commit as the code it covers | Run twice: on A1 to A6, and on the finished branch | The same two times |
| Runs again | In every run of the units, after each commit, in the tiers and in CI on every platform | When a fix changes the object | On the methods that a fix changes |
| Where | Everywhere the units run | In the cloud, on Linux | In the cloud, on Linux with Ruby 3.3 or later. Never in CI |
| Time | Under 1 second for each group | Minutes | Minutes |
| What stays in the repo | The group | A fixed example for each failure | An example for each gap in the specs |
| Blocks the merge | Yes, as any unit spec | Yes, until 0 failures are left | No score does. But each surviving change must have been looked at |

**Retained fuzz, step by step.**
1. The commit's author writes the group with `Fuzz` from `spec/support/fuzz.rb`, with a fixed seed, and two variables that set the seed and the number of runs, such as `PATH_REF_FUZZ_SEED` and `PATH_REF_FUZZ_RUNS`.
2. Before the commit, a fault is planted in the code, and the group must fail on it. The fault is then taken out.
3. A failure prints its seed and its run, and the two variables repeat it.

**Stress, step by step.** The key objects are `PathRef`, `Collectinator` and `CollectedList`. `LinkedFiles` joins them here, since two reviews found faults in it.
1. Each object's groups run with 5 seeds that aren't the spec's own, and with enough runs for 1,000,000 steps in all. It is the same spec file, as in `PATH_REF_FUZZ_SEED=101 PATH_REF_FUZZ_RUNS=20000 bundle exec rspec spec/units/paths/path_ref_spec.rb`.
2. `Collectinator` also gets larger random trees, and `LinkedFiles` deeper chains of headers, from a generator that isn't committed.
3. A failure is a defect. It is made into a fixed example that fails, and then the code is mended.

**Mutation, step by step.** The subjects are `PathRef*`, `LinkedFiles*`, `Collectinator*`, `CollectedList*` and `ShellQuoting.operators`.
1. `rake mutation:setup` installs mutant from its own Gemfile, `tools/mutation/Gemfile`. Neither the gem nor Ceedling's own lockfile names it.
2. `rake "mutation:run[PathRef*,ceedling/paths/path_ref]"` changes each method in turn, and runs the unit specs that name the subject.
3. Each change that survives is made by hand and tried under plain RSpec, since mutant reports a crashed test process as a survivor.
4. The session sorts the real survivors into three groups, and the lead decides each:
   - **A gap in the specs:** add an example that fails on that change.
   - **Code that nothing needs:** take it out.
   - **No difference in behavior,** as `return x` to `x`: leave it, with one line in the ledger.

**When, in the build's stages:**

| Stage | What runs | By |
| --- | --- | --- |
| 2, each commit | The commit's fuzz groups, first on a planted fault, and then in the units | The commit's author |
| 2, when A6 is in | Stress and mutation on `PathRef` and `LinkedFiles`, beside `review-a` | `mutation-a`, in the cloud |
| 4, the finished branch | Stress and mutation on P1b's objects. Stress once more on P1a's, since joining the halves changes what calls them | `mutation-b`, in the cloud |
| 5, each round of fixes | Stress on a key object that a fix touched, and mutation on its changed methods | The same session, dispatched again |
| 6, stop 1 | Nothing. All results are in, and the PR description gives one line for each kind | The lead |
| 7, CI | The retained fuzz alone, as part of the units | CI |

In P0, a cloud session did a million stress steps and five mutation runs within 15 minutes, beside 1,000 random projects. It found no defect and two gaps in the specs.

## Independent code reviews

No code reaches ThrowTheSwitch/Ceedling before someone who didn't write it has reviewed it. Four reviews read P1, each from its own angle and in a session of its own. A fresh session then tries each finding, and the fixes are reviewed in turn. It is the rule that the re-architecture's PRs have followed since Phase 3b.

| Review | What it reads | What it looks for | When |
| --- | --- | --- | --- |
| `review-a`, behavior | P1a, commits A1 to A6 | A project that builds on `next_version`, and here stops, builds something else, or keeps a stale file on the second build. It writes new projects: links, letter case, `..`, mixins, odd names | When A6 is in, while P1b is still being written |
| `review-b`, behavior | P1b, on the joined branch | The same for hooks, fetches, plugins' edits, entries that name nothing, and several builds in one command | When the halves are joined |
| `review-code`, the code | The whole diff, line by line, against this plan | Wrong or missing cases, callers left unconverted, threads, errors that are swallowed, calls newer than Ruby 3.0, code that is needless or harder than it must be. And the specs: for each new example, whether it fails when its code is broken | When the halves are joined |
| `review-docs`, the words | Every added comment, spec title, message, developer doc, and the draft of the user docs | The comment rule, claims that the code doesn't keep, and terms that differ from the glossary | When the halves are joined. The user docs stay uncommitted, so their diff goes into its brief |

Beside them, the lead reads each of `path-ref`'s commits before taking it. That is no independent review, since the lead writes the other half. It's why `review-code` reads both halves.

**What keeps a review independent:**
- A reviewer wrote none of the code. It gets the plan, the branch and `next_version` to compare with, and nothing of what the lead or another reviewer thinks.
- It doesn't fix what it finds. The lead does.
- A finding is tried by another session than the one that made it.

**How a finding is settled:**
1. **The reviewer reports it** with the project or the line, the result on `next_version` and on the branch, how bad it is, and whether it was run or only read. Reports are pushed as findings come in, so fixes can start early.
2. **`verify` tries it,** one session for each review. It answers confirmed, partly confirmed, or rejected, with the run that shows it.
3. **The lead settles it.** A confirmed finding is fixed test-first, as a `fixup!` commit. One that questions the interface or a settled point goes to the maintainer. The lead rejects none that is high or medium without `verify`'s run against it.
4. **It is recorded** in `p1/REVIEWS.md`: the finding, `verify`'s answer, and the commit or the reason.

**The fixes are reviewed too.** `review-fix-1` reads the fixes of the first round and what depends on them, and looks for new faults that they bring. Its findings are settled the same way, with `review-fix-2` and so on after it, until a round confirms nothing. If the third such round still confirms one that is high or medium, the lead stops and brings it to the maintainer, since the design may be at fault.

**What is pushed is what was reviewed.** Folding the fixups must leave the same tree, which an empty `git diff` against the reviewed tip shows. Any later change, from the maintainer's review at stop 1 or from CI, gets a review of its own before its push. Recordings of contract rows are checked by the lead alone.

**At stop 1** the maintainer gets the counts by review and severity, and each finding that was left open, documented as a limit or rejected. The PR description gives one line of counts.

## Perf gate

Everything runs in the Linux container with this machine idle, `next_version` and the branch taking turns, by `p1/perf_both.sh <next_version> <branch> <out file>`. It takes about 15 minutes. A bound that misses is repeated once the same way before it counts. **The bound is 3% above `next_version`'s median in each case, for the finished PR.** No half has a bound of its own. Each time below is a median of the combined prototype's runs:

| Case | `next_version` | The prototype | |
| --- | --- | --- | --- |
| 10 tests, 100 modules, clean, 15 runs | 3.44 s | 3.33 s | -3.3% |
| The same, nothing to do, 15 runs | 1.87 s | 1.76 s | -6.0% |
| 60 tests, 2,000 modules, clean, 9 runs | 16.18 s | 15.03 s | -7.1% |
| The same, nothing to do, 9 runs | 7.29 s | 5.99 s | -17.8% |
| The same with Partials, nothing to do, 7 runs | 12.49 s | 10.84 s | -13.2% |

From `out/both/r2/perf.txt`. Each half alone was within its bound too (`out/final/perf_three.txt`).

If a bound misses twice, look for the cause three ways before changing code: a second run, `stackprof`, and the same build with each commit in turn. Three faults that the prototypes had are easy to bring back:

- **Asking the disk, or folding a name, on every miss.** See "One index of names for each directory".
- **Ten threads reading one directory at once.** See "One thread reads each directory". It shows on Linux alone, since macOS gains as much elsewhere.
- **A key inside `Matchinator`.** It compares two paths 12,000 times in a build that does nothing.

## Messages

All are raised, and stop with exit code 1, but where the table says otherwise. Each is guidance, rendered by `Reportinator.generate_guidance`. `plan/messages_a.rb` and `plan/messages_b.rb` hold the calls, and the text below is their output.

| Message | Half | Where | How |
| --- | --- | --- | --- |
| A directive's escaped quote | P1a | `test_context_extractor.rb` | New |
| A test left out, since it links to another | P1a | `linked_files.rb` | New, at COMPLAIN. The build goes on |
| A release's source left out, where it may read another file | P1a | the same | New, at COMPLAIN. The release goes on |
| `--project=~name/…`, or the same in `CEEDLING_PROJECT_FILE`, that names nothing | P1a | `projectinator.rb:150` | Replaces `Could not find project filepath`, for a path that starts with `~name` |
| `TEST_INCLUDE_PATH()` names no directory, and the same through a link | P1a | `include_pathinator.rb:52-61` | Replaces `… not found` |
| Two default project files | P1a | `projectinator.rb:119-123` | Today's, without "working directory", which the glossary retires |
| A `..` after a link, where both readings exist | P1a | `configurator_paths_validator.rb`, `include_pathinator.rb` | New, at COMPLAIN. The build goes on |
| One entry, or several, that name nothing | P1b | `configurator_paths_validator.rb` | Replaces `Config path … does not exist in the filesystem` |
| The same under `check` and `cppcheck:` | P1b | the same | New text, in place of the same error |
| The same under a listing task | P1b | the same | New, at COMPLAIN. The task goes on |
| A plugin's late change | P1b | `collectinator.rb` | New |
| A shell operator in an entry or a setting | P1b | `configurator.rb` | New, at COMPLAIN. The build goes on |
| `\` in the project root | P1b | `build_root_policy.rb` | New |
| No header files | P1b | `include_pathinator.rb:18-22` | Today's second option names `files:include`. That task is `files:header` |

**Directive-quote (raised)**
```
'test/test_port.c' can't be built. TEST_SOURCE_FILE("src/my\"port.c") holds \", and Ceedling can't read a quote in a build directive's path.

Rename the file or directory so its path holds no ".
```

**Dropped-test (COMPLAIN)**
```
This build leaves out a test. 'test/uart/test_uart_port.c' is the same file as 'test/spi/test_spi_port.c', which Ceedling runs in its place.

HOW THIS HAPPENS: Both are symbolic links to 'test/common/port_checks.c', and Ceedling counts links to one file as one file.

OPTIONS:
1. To run both, replace one link with a copy of the file.
2. To run only one, leave the other out under :files ↳ :test, as in '-:test/uart/test_uart_port.c'.
```

**Dropped-source (COMPLAIN)**
```
This release may lack code. 'src/b/uart.c' is the same file as 'src/a/uart.c', which Ceedling compiles in its place.

HOW THIS HAPPENS: Both are symbolic links to 'common/uart.c', and Ceedling counts links to one file as one file. The name "cfg.h" in 'src/b/uart.c' finds 'src/b/cfg.h'. In 'src/a/uart.c' it finds 'src/a/cfg.h'.

To compile both, replace one link with a copy of the file.
```

The end of HOW THIS HAPPENS says which case it is. Where one link finds nothing, it ends `In 'src/a/uart.c' it finds no file of the project.` For a macro or an `#include_next` it reads `'src/b/uart.c' has an #include whose header only the compiler can find: one that a macro names, or an #include_next. Each link may read a different one.`

**Tilde-project (raised)**
```
Ceedling can't find the project file '~bob/p.yml', which --project names.

HOW THIS HAPPENS: Ceedling reads '~bob' as a directory of that name in the working directory.

OPTIONS:
1. Check the path's spelling.
2. If you mean bob's home directory, write its full path. Or let the shell fill it in, with a space in place of any = and no quotes, as in --project ~bob/p.yml.
```

**Tilde-project, from the environment (raised)**
```
Ceedling can't find the project file '~bob/p.yml', which the environment variable CEEDLING_PROJECT_FILE names.

HOW THIS HAPPENS: Ceedling reads '~bob' as a directory of that name in the working directory.

OPTIONS:
1. Check the path's spelling.
2. If you mean bob's home directory, write its full path.
```

**Directive-include-path (raised)**
```
The build stopped. 'vendor/inc', which TEST_INCLUDE_PATH() names in 'test/test_uart.c', doesn't exist.

OPTIONS:
1. Check the path's spelling. Ceedling reads it from the project root.
2. Create the directory.
```

**Directive-include-path, through a link (raised)**
```
The build stopped. 'vendor/sdk/../port/inc', which TEST_INCLUDE_PATH() names in 'test/test_uart.c', doesn't exist.

HOW THIS HAPPENS: 'vendor/sdk/' is a symbolic link to 'shared/sdk-2.1/'. A `..` after a link leaves the link's target, as it does for the compiler, so this path is 'shared/port/inc/'.

Write the path without the link, as in TEST_INCLUDE_PATH("vendor/port/inc").
```

**Climb-two-readings (COMPLAIN)**
```
The build may use other files than you mean. :paths ↳ :include entry 'vendor/sdk/../port/inc' names 'shared/port/inc/'.

HOW THIS HAPPENS: 'vendor/sdk/' is a symbolic link to 'shared/sdk-2.1/'. A `..` after a link leaves the link's target, as it does for the compiler. 'vendor/port/inc/' exists too.

OPTIONS:
1. If you mean 'shared/port/inc/', write that.
2. If you mean 'vendor/port/inc/', write that.
```

**Two project files (raised)**
```
Ceedling can't choose a project file. Both 'project.yml' and 'ceedling.yml' exist in the project root.

OPTIONS:
1. Remove or rename one of them.
2. Name the one to use with --project.
```

**Missing-one (raised)**
```
The build can't start. :paths ↳ :test entry 'tset/**' matches no directory.

NOTE: Ceedling looked after the :pre_build and :pre_test_build hooks, so a directory that one of them makes counts.

OPTIONS:
1. Check the entry's spelling.
2. Create the directory.
3. Remove the entry.
```

**Missing-many (raised)**
```
The build can't start. 3 entries of the project file name nothing.

ENTRIES:
• :paths ↳ :test entry 'tset/**' matches no directory
• :paths ↳ :include entry 'vendor/sdk/inc' names no directory
• :files ↳ :source entry '+:src/extra.c' names no file

OPTIONS:
1. Check each entry's spelling.
2. Create what an entry names.
3. Remove the entry.

Ceedling looked after the :pre_build and :pre_test_build hooks, so what one of them makes counts.
```

**Missing-listing (COMPLAIN)**
```
This list may be incomplete. :paths ↳ :include entry 'vendor/sdk/inc' names no directory.

NOTE: A listing task runs no dependency fetch and no build hook, so a directory that one of them makes may not exist yet.

OPTIONS:
1. Check the entry's spelling.
2. Run a build, then list again.
```

**Late-edit (raised)**
```
The build stopped. 'plugins/mine/lib/mine.rb' changes COLLECTION_ALL_TESTS at line 12, after Ceedling collected this build's files.

HOW THIS HAPPENS: Ceedling collects the files right after the :pre_test_build or :pre_release_build hook. A later change can't reach the build, so the lists are frozen.

Make the change in the plugin's setup(), or in its pre_build(), pre_test_build() or pre_release_build().
```

**Missing-check (raised)**
```
The project configuration has an entry that names nothing. :paths ↳ :include entry 'vendor/sdk/inc' names no directory.

NOTE: This command runs no dependency fetch and no build hook, so a directory that one of them makes may not exist yet.

OPTIONS:
1. Check the entry's spelling.
2. Create the directory.
3. If a build makes the directory, run the build first.
```

**Operator-entry (COMPLAIN)**
```
The build may use a wrong path. :paths ↳ :include entry 'inc/a$HOME' holds $, which the shell expands even inside double quotes.

HOW THIS HAPPENS: Ceedling passes each path to the shell inside double quotes, and doesn't support a path that holds a shell operator.

Rename the directory so its path holds no $.
```

**Operator-setting (COMPLAIN)**
```
The build may use a wrong path. :project ↳ :build_root ⇒ 'b%OS%' holds %, which cmd.exe expands even inside double quotes.

HOW THIS HAPPENS: Ceedling passes each path to the shell inside double quotes, and doesn't support a path that holds a shell operator.

Choose a build root whose path holds no %.
```

**Operator-quote (COMPLAIN)**
```
The build may use a wrong path. :paths ↳ :source entry 'src/my"lib' holds ", which ends the double quotes Ceedling puts around each path.

HOW THIS HAPPENS: Ceedling passes each path to the shell inside double quotes, and doesn't support a path that holds a shell operator.

Rename the directory so its path holds no ".
```

**Root-backslash (raised)**
```
Ceedling can't load this project. The project root '/home/me/work/a\b' holds \, which Ceedling reads as a directory separator.

Rename the directory so its path holds no \.
```

- **Where one of the two paths is itself the file,** the message says so: `'src/uart.c' is a symbolic link to 'src/impl_uart.c'`.
- **The space in `--project ~bob/p.yml`** is what works. A shell expands `~bob` only at the start of a word.
- **The message for a missing entry names the hooks that ran.** In a release that is `:pre_release_build` in place of `:pre_test_build`. A directory that only the release's hook makes still stops `test:all`, and the docs say to make it in `:pre_build`, which every build runs.
- **The late-change message** takes its file and line from `caller_locations`, skipping Ceedling's own frames.

## Docs and Changelog

**Developer docs,** commits A7 and B8. They describe the code as it then is.

| Doc | P1a | P1b |
| --- | --- | --- |
| `paths/PATHS.md` | "Intake" takes the table "Intake, by source". "Spellings" gains the place, which lists and indexes compare in the key's stead. New: "Two links to one file", with `LinkedFiles`. "The case rule" keeps the probe and gains its guard and its rule for a directory that can't tell. "Code" | |
| `paths/EDGES.md` | "Mixins" compare by key. `:134` and `:236` keep the probe. Directives read `\` as a separator | "The collection point": one call after the hooks, the preview, entries that name nothing, single-file tasks. Plugin entries are collected apart. A dependency's source directory is on no search path. The operator table |
| `paths/GLOSSARY.md` | `:27` key and `:28` case probe stay. New: place | `:172` collection point. A row for the preview. `:226` |
| `paths/README.md` | `:94`, the rows of `PathRef` and `ListedPath`, and a new row for `LinkedFiles` | The rows of `PathList`, `CollectedList` and `Collectinator`. `CollectionIndexes` stays. Rule 12, `:93`, already holds |
| `paths/LOOKUP.md` | A lookup finds each link under its own path | `:23` already holds. Where an index comes from |
| `PARTIALS.md` § Directive arguments | A `\` is a separator, and `\"` stops, in all three directives | |
| `filesystem/PATH_HANDLING.md` | `:23`, `:44`, `:291`, `:315` | `:46`, `:267`, `:315-338` |
| `test_invoker/PIPELINE.md` | `:160`, the shared index of names | The collection point between the hook and stage 1. Stage 2's own list of headers |
| `CONTRACTS.md` | "Resolution" and "Partials" gain the new rows. `:106`, on a mock's letter case, stays | § COL and § CLI gain theirs |

**User docs,** last of all, as uncommitted diffs for the maintainer's review. Every page here that speaks of paths or `#include`s links the glossary of terms, which this PR adds to `testing-guide/conventions.md` as "Path terms": path, project root, search path, collection, symbolic link. Terms appear there only when a page uses them.

| File | Half | Change |
| --- | --- | --- |
| `docs/mkdocs/testing-guide/build-directives.md:190-193`, `docs/mkdocs/reference/build-directives.md:38-39` | P1a | "Write `/` between directories. Ceedling reads `\` as a separator too, on every platform, so a name that holds a `\` or a `"` can't be given here." And `..` after a symbolic link leaves the link's target |
| `docs/mkdocs/configuration/reference/paths.md:216-221`, `files.md` | P1a | `..` after a symbolic link leaves the link's target. Two links to one file count as one: `test:all` and a release take the first listed, a test or source named by its path is used under that path, and `-:` leaves out the path it names |
| `docs/mkdocs/testing-guide/conventions.md` | P1a | "Path terms". One paragraph on letter case: an `#include` counts as your compiler and disk take it, and a mock's name must match its header's exactly |
| `docs/mkdocs/getting-started/command-line.md` | P1a | In an option, `~/` is your home directory, and `~name` is a name in the project, in `CEEDLING_PROJECT_FILE` too. To reach another account's home, write its full path, or put a space in place of the `=` |
| The same, `:144-147`, and `docs/mkdocs/reference/command-line.md:60` | P1b | `check` stops on an entry that names nothing. It runs no hook and no fetch, so run it after a build where one of those makes a directory |
| The same, `:352-379` | P1b | `paths:*` and `files:*` list what is on disk now, and warn of an entry that names nothing. `:356-359` name the `files:` tasks under `paths:*`, which is a slip: they become the `paths:` ones |
| `docs/mkdocs/configuration/reference/paths.md`, `files.md` | P1b | When Ceedling collects files, by the table "Today, and after" without its first column. An entry that names nothing stops a build |
| `docs/mkdocs/configuration/reference/libraries.md:69-74` | P1b | "An entry that collects no existing directory" stops a build, like any `:paths` entry |
| `docs/mkdocs/configuration/global-collections.md:3`, `:8-10`, `docs/mkdocs/reference/global-collections.md:3`, `:8-10`, `docs/mkdocs/reference/index.md:53` | P1b | Every collection is a `PathList`. What one holds before, during and after a build |
| `docs/mkdocs/plugins/command-hooks.md:120`, `:150`, `:168` | P1b | A file that `:pre_build`, `:pre_test_build` or `:pre_release_build` writes is part of that build. A directory that a `:paths` entry names, and that both kinds of build need, is made in `:pre_build` |
| `docs/mkdocs/plugins/dependencies.md:253`, `:257` | P1b | `files:header` is the task's name. Both list a dependency's files only once they have been fetched and built |
| `docs/mkdocs/development/plugins/plugin-subclass.md` | P1b | `path_entries`, `redefine_element` with a block, and when a change can still count |
| `docs/mkdocs/development/plugins/rake-tasks.md:48` | P1b | No edit to the example. One sentence: `COLLECTION_ALL_TESTS` there holds the files of the build that the task starts |
| `docs/Changelog.md`, 1.3.0 | both | Fixed: rows 1, 2, 4 and 6 to 11 of "What a user can notice", one entry each, with [#959](https://github.com/ThrowTheSwitch/Ceedling/issues/959) on the first. Changed: rows 3 and 5, and the 13 rows of "What stops or changes". Each links its PR and its docs section |
| `docs/BreakingChanges.md`, 1.3.0 | both | The 13 rows, each with the user's line before and after. The table for plugin authors covers all 25 collections, and gains the seven rows of "P1b: plugins". It shows `redefine_element` with a block first, and says that the block needs 1.3.0, since the rest of that table also works with 1.2.x |
| `docs/KnownIssues.md` | both | A new `## 1.3.0 — Prerelease`. P1a: Clang's `\` and a tab in a header's name make its sources compile each time. And hard links to one file count as two files. Coverage data of a test that `test:all` leaves out stays until `clobber`. P1b: a misspelled task name fetches and runs hooks before it stops |

Every 1.3.0 link goes to the `1.3.0` docs, as P0's do.

## Risks that both halves share

- **A link left out can hide a failing test.** Two links to one test were two tests, and now `test:all` runs one. The warning says so, and a CI job that reads only the exit code won't see it. The interview took this knowingly.
- **No spec noticed most of the faults the prototypes had.** A dependency's `x.c` chosen over the project's, a header directory lost from a list, a linked source compiled beside the wrong headers, two links lost to a plugin's filter: every tier stayed green with each. So A1 and B1 pin each one before any code changes, and the trial scripts compare whole builds.
- **Both halves change some of the same files,** and two people write them side by side: `include_pathinator.rb`, `test_invoker.rb`, `release_invoker.rb`, `dependencies.rb`, `build_root_policy.rb`, `test_search_paths.rb`, `file_path_collection_utils.rb`, `file_finder.rb` and the `.rake` files. P1b's commits are put behind P1a's by hand, as the combined prototype was.
- **Windows is read and not run** until CI, and the probe asks a Windows disk in a new way. Windows mode covers the text rules, and this Mac's folding volume covers the probe. `mine/missing_dir.rb` covers drive letters. It found two faults in the prototype: a directory asked about before it existed never folded, and `c:/` and `C:/` were two places.

## Other plans

Each needs a correction, which the ledger holds under "Corrections waiting for later plans". This plan edits none of them.

| Plan | What P1 gives it that it doesn't expect |
| --- | --- |
| P2 | No `:include` source, so P2 adds it. Its "root that keeps case" is `PathRef.folds?`, asked for each directory. Lists hold every link to a file, and compare by place. A lookup gives the name asked for |
| P3 | No `build_subpath` on `PathRef`, so P3 adds it. The bases come at each build's point, one call after its hooks. Build paths come from `place`, and not from `key`: two links to one source, compiled by two tests, are two objects |
| P5 | `preview( family )` is kept until something may have written files. A plugin's entries are collected apart. `PATHS_LIBRARIES` is as today, and never frozen. Each build makes its own set. A release compiles a linked source once, by `LinkedFiles`, and may warn |
| P7b | `TEST_INCLUDE_PATH()` headers already have a list of their own. Headers compare by `place`, so two links to one header are two headers, as today |
| P7c | A quoted Partial directory reads `\` and `\\` as separators, and `\"` stops. D143's table of C escapes goes, and the contract oracle's reader follows |
| P8 | The same rule for `test:path`. `expandify_element` already takes a `PathList` |

## Catalog entries

| Entry | Half | What closes it |
| --- | --- | --- |
| DC-007 | P1a | `..` after a link is taken as the compiler takes it |
| DC-045 | P1a | The probe says where letter case counts, for each directory, and a miss asks by it |
| DC-046 | P1a | One fold, `PathRef.fold` |
| DC-047 | P1a | One place for a directory reached through a link, and one key for a file, through every link |
| DC-090 | P1a | `~name`, one rule for each way in |
| DC-091 | P1a | Mixins compare by key |
| DC-092 | P1a | Names from compilers |
| DC-061 | P1b | Closed by the decision that a dependency's source directory joins no search path. #1517 did the other half |
| DC-062 | P1b | A glob among `:includes` expands at the point, for the release too |
| DC-072 | P1b | `-L` leaves out the build directory, as `-I` does. Plugins' library directories stay off `-I` by decision |
| DC-073 | P1b | A glob over a missing directory gives no directory |
| DC-075 | P1b | The shell-operator check |
| DC-095 | P1b | The collection point after the hooks. It closes #959 |

`phase2/check_closure.rb` reads this list. `components.yml` lets each component here ship in P1.

## Build stages

One local session, Opus 5.6 high, leads the PR and writes P1b. A cloud session writes P1a beside it. Whoever writes or reviews code runs at high effort, since the judgment is in keeping every other answer the same.

| Part | Kind | Who |
| --- | --- | --- |
| P1b, commits B1 to B8 | Judgment: when a list is made, and what a plugin may still change | The lead, Opus 5.6 high |
| P1a, commits A1 to A7 | Judgment, and specified here to the line | Cloud, `path-ref`, Opus 5.6 high. The lead reads each commit before it is taken |
| Running tiers, campaigns, stress, mutation | Mechanical | Cloud, Sonnet 5.6 medium |
| What each surviving mutation means | Judgment | The lead, from the session's sorted list |
| Review and verification | Judgment | Cloud, Opus 5.6 high |
| User docs and messages | Judgment of words | The lead |
| macOS trials, the perf gate, Bullseye | Needs this machine | The lead's session, by script |

| Cloud session | Model | Takes | Starts |
| --- | --- | --- | --- |
| `path-ref` | Opus 5.6 high | A1 to A7, pushed commit by commit | At once, from `base/p1-start` |
| `review-a` | Opus 5.6 high | Behavior of P1a. See "Independent code reviews" | When A6 is in |
| `review-b` | Opus 5.6 high | Behavior of P1b | On the joined branch |
| `review-code` | Opus 5.6 high | The whole diff against this plan, and its specs | The same |
| `review-docs` | Opus 5.6 high | Comments, messages and docs | The same |
| `tiers` | Sonnet 5.6 medium | Units, FFF, integration, contract and system tiers, coverage, Ruby 3.0, Windows mode | On the joined branch |
| `campaign-a`, `campaign-b` | Sonnet 5.6 medium | The old-against-new scripts of each half that run on Linux | The same |
| `mutation-a` | Sonnet 5.6 medium | Stress and mutation on `PathRef` and `LinkedFiles` | When A6 is in |
| `mutation-b` | Sonnet 5.6 medium | Stress and mutation on `Collectinator`, `CollectedList` and `ShellQuoting.operators`, and stress on P1a's two | On the joined branch |
| `verify-<review>`, one for each review | Opus 5.6 high | Each finding, by experiment | As each review reports |
| `review-fix-<n>` | Opus 5.6 high | The fixes of one round, and what depends on them | When that round's fixes are in |

They run on the maintainer's fork through `ceedling-cloud/dispatch.sh`, each by "How sessions and agents run without prompts", and each pushes `cloud/p1-<tag>` with a report. **Each brief holds** `p1/briefs/common.md`; the sections of this plan it needs; the comment rule word for word if it writes code; the trial scripts it runs, since the fork doesn't have them; and the report's form. It also says to work alone, with no helper agents: in P0, sessions that started helpers stalled at a prompt nobody saw. A reviewer gets the plan and the diff, and not the lead's opinion of either. No brief holds personal details, local paths or the Bullseye key file, since the fork is public.

### How sessions and agents run without prompts

Every cloud session and every agent of this build may work as auto mode does: it acts without asking, within the limits in "Permissions".

| Who | How it gets there |
| --- | --- |
| A cloud session | `dispatch.sh` is given `--permission-mode auto`. The fork's `base/*` branches also hold `"defaultMode": "acceptEdits"`, as in P0 |
| The lead's session | The maintainer starts it in auto mode. The prompt that loads the build says so first |
| An agent of the lead's session | It follows the lead's mode |

- **A committed setting can't turn auto mode on.** Claude Code's docs say that `auto` has no effect in a project's settings file. They name one control for a cloud session, the mode menu on its web page. They don't say whether the option carries over from the command line.
- **So stage 1 tries it once,** in a session of a few minutes beside the other work. It reads the session's mode if that shows, and runs what stopped a session in P1's planning, `rm -rf "$DIR"/*` in a directory it made. It also installs a package, starts a background job, commits and pushes.
- **If the option doesn't carry over,** the sessions run in `acceptEdits`. In P0's two trials and P1's planning that mode asked for nothing but that one form of `rm`. Briefs then say to delete with `find "$DIR" -mindepth 1 -delete`. The lead tells the maintainer, who can choose Auto in a session's menu.
- **When auto mode refuses a command,** the session finds another way and says so in its report. It doesn't wait, and it doesn't try to get around the refusal. The lead looks for a stalled session every 5 minutes, and sends the maintainer its link.

### Stages

1. **Start.** Fetch. If `master` holds anything that `next_version` doesn't, a sync PR comes first (see "Permissions"). If `next_version` has moved past 5de7bdd2, map every cite through the diff. Make the worktree `p1` with its submodules, one more for taking P1a's commits, and a third, unchanged, to compare with. Push `base/p1-start`, and dispatch `path-ref` and the trial of auto mode. Run units, FFF and integration once as the baseline.
2. **Commits.** The lead writes B1 to B8 on `next_version`. Write the code fresh, with comments: the prototypes show that each conversion works, and aren't to be copied. See every new example fail on a planted fault. Between commits, read what `path-ref` has pushed. Dispatch `review-a` and `mutation-a` when A6 is in.
3. **Join the halves.** Put B1 to B8 behind A7, one commit at a time, by hand where both change a file. In B4, `PathRef.forget` moves into `Collectinator#point`, and `LinkedFiles#tests` takes what the lambda gives. In B6 the plugin's `forget` moves into `#refresh`. Run units, FFF and integration after each commit, and both sets of trials on the last.
4. **Checks on the finished branch.** Push `base/p1-done`, and dispatch the tiers, the campaigns, `mutation-b`, `review-b`, `review-code` and `review-docs`. Meanwhile, on this machine, in this order:
   - `verify_local.sh` for units, FFF, integration and lint. It detaches the worktree, so reattach the branch after
   - `rake specs:contract:parallel` on macOS
   - the trials on macOS, and `each_commit.sh`, so each commit passes alone
   - with the machine idle, the perf gate
   - the Bullseye spec in its image
5. **Settle the reviews,** as "Independent code reviews" says. A `verify` session tries every finding. Fix confirmed ones test-first, as `fixup!` commits, and repeat the checks they touch, stress and mutation included. Each round of fixes gets a review of its own, until a round confirms nothing.
6. **Stop 1: the maintainer's review.** Rebuild the branch signed with `build_upstream.sh`, folding the fixups, and run `each_commit.sh` on the final commits. Write the PR description in `phase4/pr-drafts/p1.md`. Leave the user docs as uncommitted diffs. Report, and wait. Nothing has reached ThrowTheSwitch/Ceedling yet.
7. **The PR.** On the go-ahead, commit the user docs, push, and open the PR to `next_version`, ready and not as a draft, since marking a draft ready starts no CI run. Its first run records Windows. Commit the recordings, and merge when the second run is green.
8. **Finish.** Cancel the `next_version` run that the merge starts. Results into the ledger, the tracker, HANDOFF.md and this plan's Status. Delete this build's branches, on the fork too, and its worktrees. Check each is clean, then use `--force`, which submodules require. Write P2's planning prompt, `phase4/p2-plan-session-prompt.md`, on the model of P1's, with every correction the ledger holds for P2.

If a cloud session stalls or its work doesn't hold up, dispatch it once more, or do that task here. If `path-ref` isn't done when B8 is, the lead writes what is left of it.

**The PR description** follows the maintainer's rules for every PR: plain language, a summary and then the background, a thesis statement for each paragraph, the outcome first, and tables for results. It covers, in order: what was wrong, by a user's example; what a user can notice, and what stops; what a plugin author must change; what did not change, and how that was checked; the checks, the perf table, and coverage before and after; one line each for review, fuzz, stress and mutation; and limits. It names no plan, decision or catalog number.

## Permissions

Approval grants these to the build session.

**Allowed**
- Changes under `lib/ceedling/`, `plugins/`, `spec/` and the files of `bin/` that the checklist names: `projectinator.rb`, `cli_helper.rb`, `composinator.rb`, `mixinator.rb`, `actionator.rb`, `app_cfg.rb`, `cli_handler.rb`.
- The contract rows this plan names, their recordings on all three platforms, and `phase3a/row-map.json`.
- The user docs in the table above, and no other.
- Local commits, worktrees, containers, a case-sensitive disk image for the macOS trials, and signed rebuilds of `paths/p1-collections`.
- On the maintainer's fork, the fork: fast-forwarding its `master`, pushing `base/p1-start`, `base/p1-a6`, `base/p1-done` and one `base/p1-fix-<n>` for each round of fixes, and the cloud sessions' `cloud/p1-*` branches. The fork is public, so the code is visible there before stop 1.
- The cloud sessions in "Build stages", and the trial of auto mode there. One re-dispatch of each, one review, one `verify` and the checks again for each round of fixes, and local agents for the same work if a cloud session fails.
- **Every cloud session and every agent of this build may do, without asking, what auto mode allows:**
  - run any shell command its task needs, background jobs and long runs included
  - install packages and gems, and download what those need
  - make, change and delete files in its own checkout, in worktrees it made, and in temporary directories
  - commit, and for a cloud session push to its own `cloud/p1-<tag>` branch on the fork
  - read the web for documentation
- Starting a cloud session with `--permission-mode auto`, and keeping the `acceptEdits` setting on the fork's `base/*` branches.
- At the start, if `master` is ahead: one sync PR from `master` to `next_version`, its CI run, and its merge with a merge commit when CI is green. It changes nothing by hand. A conflict stops the build.
- After the go-ahead at stop 1: pushing the branch to ThrowTheSwitch/Ceedling, opening one PR from it to `next_version`, its CI runs and re-runs, and further pushes to that branch for Windows recordings and for CI failures this PR causes.
- Merging the PR with a merge commit when every line of "Verification" holds, and cancelling the `next_version` run it starts.
- After the merge, deleting the branch, this build's fork branches, and its own local branches and worktrees.
- The ledger, the tracker, HANDOFF.md, this plan's Status, and files under `paths-rearch/`.

**Not included**
- Any push to ThrowTheSwitch/Ceedling before the go-ahead at stop 1, but for the sync PR above, or to any branch there but `paths/p1-collections` after it.
- Any push to `master`, and any direct push to `next_version`.
- Any force push, on either repository.
- The Workflow tool.
- `.claude/` in any commit for ThrowTheSwitch/Ceedling, and any change to the permission settings on this machine. Auto mode needs none: the maintainer picks it when the session starts.
- For a cloud session or an agent: a push to any other branch, piping a download into a shell, deleting files it didn't make outside its checkout, answering a permission prompt, or getting around a refusal. Auto mode would let a session push to more branches than this plan does, and the plan's limit holds.
- `vendor/`, `.github/`, `tools/`, `examples/`, `assets/`, the contract harness's code, and any other file of `bin/`.
- Other plans' files, and branches, worktrees or containers this build didn't create.

## Stop conditions

The build stops and reports, rather than continuing, when:
- a trial script finds a difference this plan doesn't name
- a recorded contract result changes that this plan doesn't name, `RES-020` above all
- a project that passes on `next_version` stops, or a test goes missing, outside the table "What stops or changes"
- an existing spec's expected value must change beyond the conversions in the checklists
- a fix needs a file outside the permissions
- a perf bound misses twice
- the sync PR conflicts, or its CI fails
- joining the halves needs more than the moves that stage 3 names and the conflicts in the files both change
- a CI failure isn't plainly this PR's to fix
- a review finding questions the interface or a settled point
- the third round of fixes still has a confirmed finding that is high or medium

## Verification

All must hold before the merge:
- No `pending` example this PR added remains.
- Each old-against-new script gives its recorded output, and each planted fault is caught.
- Units, FFF and integration: 0 failures, and no example lost against `next_version` but those the checklists name. The changed specs also pass alone, in another order, in Windows mode and on Ruby 3.0.
- The contract tier: 0 failures on all three platforms, and no recorded result changed but those named.
- System specs: 0 failures on all three platforms, and Bullseye's in its image.
- P1a: `grep -rn 'WINDOWS' lib bin --include='*.rb'` finds no fold of its own but in `path_ref.rb`, `project_paths.rb` and `build_roots.rb`.
- P1b: nothing in `lib/` or `plugins/` writes a collection but through `Collectinator`. An example checks it by loading each bundled plugin and building.
- The stress runs: at least 1,000,000 steps over 5 seeds for each object that "Fuzz, stress and mutation" names, 0 failures left, and run again on each object that a later fix touched.
- Each surviving mutation has an example, a removal or a written reason. No score is asked for.
- Every bound in "Perf gate" holds.
- RuboCop: 0 new offenses, and the todo file is regenerated last if it shrinks.
- Coverage: combined no lower than `next_version`'s, and `PathRef`, `LinkedFiles`, `Collectinator` and `CollectedList` at 100% of lines and branches from units alone.
- Each commit passes by itself.
- The PR's diff holds no file under `.claude/`.
- Every changed or new comment meets the comment rule. A search of the diff's added lines finds no issue number, no plan or catalog ID, and no comment about a past state.
- One full CI run green on the final commit.
- All four reviews and the review of the last fixes have reported, on the tree that is pushed. Each finding has its outcome in `p1/REVIEWS.md`, and no confirmed one is left open.
- The maintainer's go-ahead at stop 1.

## Estimate

About 5 hours 35 minutes from the build session's start to the merge, without the wait at stop 1: 3 hours 5 minutes before it, and 2 hours 30 minutes after. P0 took 2 hours of machine time and 61 minutes for its one CI run. The session gives clock times when it starts.

| Stage | Machine time | CI | The maintainer |
| --- | --- | --- | --- |
| 1, start | 10 min | A sync PR, if one is needed, adds about 65 min before stage 2 | |
| 2, the commits | 75 min, both halves side by side | | |
| 3, joining them | 20 min | | |
| 4 and 5, checks, review and fixes | 70 min, with one round of fixes and its review. Each further round adds about 25 min. The perf gate has this machine to itself for about 20 min of it | | |
| 6, stop 1 | 10 min to prepare | | About 45 min of reading: the PR description and the user docs |
| 7, CI | 10 min of recording | About 2 h 5 min: two runs, one after the other | |
| 8 | 15 min | | |
