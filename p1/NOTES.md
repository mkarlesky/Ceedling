# P1 planning notes (the planning session)

Evidence from this machine, on 5de7bdd2. Output is in `out/entries-before/` (Linux container) and `out/entries-before-mac/`. `entries.sh` makes each project.

## Catalog entries on today's code

| Entry | Today | Case |
| --- | --- | --- |
| DC-007 | **Fails.** A test holds `#include "../lnk/../b.h"`, where `lnk` links to `real/sub`. GCC and Clang both open `real/b.h` (`dc007_compiler.sh`). Ceedling removes `lnk/..` as text and stops with `Found no file 'b.h' in search paths`, with preprocessing and mocks (`dc007_tests`) and with neither (`dc007_control`). The same include in a *source* file has no fault under `:none`: the cache names `real/b.h`, and an edit rebuilds (`dc007`) | `dc007*` |
| DC-045 | Fails: `#include "A.h"` stops with `Found no file`, on Linux (rightly) and on macOS (the fault) | `dc045` |
| DC-047 | Fails: `-I` holds `proj/lnk` and `proj/other`, one place | `dc047` |
| DC-061 | **Half fixed by #1517 (31f36e4f).** The sources join the release. The `:source` directory is still not on the release's `-I`, so `dep.h` isn't found unless `:includes` names it too | `dc061`, `dc061_inc` |
| DC-062 | **Test half fixed by #1517.** The plugin collects again after each fetch and build, so the first build has `dep/include/deep` on `-I` | `dc062` |
| DC-072 | Fails: `./**` under `:libraries` puts the build directory in `-L` and not in `-I` | `dc072` |
| DC-073 | Under `:paths`, a missing glob base stops the load, so nothing reaches `-L` | `dc073` |
| DC-075 | Fails: `inc/a$HOME` draws no warning | `dc075` |
| DC-090 | Fails: `--project '~root/project.yml'` reads `/root` | `dc090` |
| DC-091 | Fails: `lnk/twice.yml` merges twice, and `TWICE.yml` too on macOS | `dc091` |
| DC-095 | Fails for all three hooks. `test:test_gen` fails on the second build too, since the lookup comes before the hook | `dc095_*` |
| A hook's directory | `:include: [gen]`, which a `:pre_build` hook makes, stops the load | `hook_dir` |

## Against the draft

- **The key, proven.** `intake`'s 18 symlink projects, rerun here on Linux and on macOS (`links_here.sh`, `links_mac.sh`, `out/links/`): all 54 rows are the same on both, and the session's 48 rows match.
  - With the whole real path as the key, 7 projects run fewer tests and say nothing. In `two_tests_fail` the lost test is the failing one, so `test:all` exits 0 where it exits 1 today. `two_variants` stops with `undefined reference`.
  - With directory links followed and file links kept, every project gives today's result but `minus_link`.
  - `minus_link` is a fault today: `-:test/uart/test_common.c`, where that file is a link, removes nothing and says nothing. It works with the new key.
  - A directory must resolve whole, its own last link too. Otherwise a build root that is a link stops the build.
- **The key.** The draft makes it from the whole real path. Two links to one test file are two tests today (`symlink_tests`), and that key would make them one. Today's `FilePathCollectionUtils#real_key` resolves the directory alone and keeps the file's own name.
- **The Dependencies plugin** is not the one the draft converts. `add_headers_and_sources` now runs at Rake load and after each fetch and build, through `replace_added`, `add_missing` and `SOURCE_COLLECTIONS`. It calls `replace` and `<<` on collections, which a frozen one refuses.
- **An explicit collection point** (`point/refill.rb`, output in `out/point-before/` and `out/point-refill/`). Collections are built at load as today. After `:pre_test_build` and `:pre_release_build` they are collected again into the same objects, and each edit made since the last collection is applied again.
  - It fixes `dc095_pre_build` and `dc095_pre_release`. `redefine_element` in `setup` and in `pre_build`, `<<` in `setup`, and the Dependencies plugin all give today's results.
  - No constant is lazy, so none can set the point early.
  - Cost of the second collection in the container: 0.03 s of a 1.06 s no-op with 100 files, and 0.24 s of 6.5 s with 2,000 (3.7%). So the first collection should happen only when something reads a list before the point.
  - Collecting alone takes 20 ms with 100 files, 160 ms with 2,000 and 1 s with 10,000 (`point/cost.rb`), about 2% of a no-op at each size. So collecting twice in every build misses a 3% bound or comes close to it.
  - `timing`'s 45 plugin cases, rerun here against its lazy stand-ins and against the refill: both give the results P1 wants for every read and edit before the point. They differ on an edit after the point, which the lazy version refuses and the refill, which doesn't freeze, accepts. The refill also puts a renamed file at the end of its list.
  - Not covered by the trial: freezing, a release that reads no test collection, the single-file check, and lists a task body filters before the hook (`test:pattern`, `test:path`).
- **`clean` and `clobber`** read no collection: every pattern in `tasks_filesystem.rake` and the five plugins' `.rake` files is built from a build path. Point 4 is settled.
- **A `-:` entry for an unfetched file** (`minus_only`): build 1 warns `leaves out nothing`, and `files:source` afterward lists `kept.c` alone. Build 2 is silent. A `+:` entry for one stops the load on every build until the directory exists (`minus_unfetched`).
- **`redefine_element` in `setup`** works today and BreakingChanges tells plugin authors to use it (`redefine_setup`). So does an append with `<<` (`append_setup`).
- **Third design, settled (11:30-11:52 EST).** One explicit call right after the hook sets the point. Every collection is a `CollectedList`, a `PathList` that asks `Collectinator` for its files. Prototype: `worktrees/p1-point`, fuller copy in this session's scratchpad (`point2`).
  - Speed, `p1-point` against `next_version`, medians (`out/perf_point.txt`, `perf_sum.rb`): small clean -1.0%, small no-op +1.7%, large clean -2.3%, large no-op +0.9%, Partials no-op +1.4%.
  - `timing`'s 45 plugin cases: 23 same. The rest differ as wanted: a hook's files found on the first run, or an edit after the point refused (`out/point2-plugins.txt`).
  - Its harder cases (`out/point2-more.txt`): a dependency kept in `build/dependencies` needs a plugin's entries collected without the build root's rule. `PATHS_LIBRARIES <<` after the point is ignored, so that list is frozen at the point too. A hook that reads `COLLECTION_ALL_HEADERS` no longer sees a `TEST_INCLUDE_PATH()` header.
  - Missing entries (`out/point2-missing.txt`): all 64 kinds of entry tried give today's exit code, and `hook_dir` and `minus_unfetched` go from 1 to 0.
  - Single-file tasks (`out/point2-single.txt`): a file a hook or a dependency makes builds on the first run. A plugin's task that reads `t.source` of a `test:a` prerequisite gets nil, since the rule has no source.
- **A dependency's `:source` on `-I`** (`trials/mine/trial/source_on_i.rb`, `out/source_on_i.txt`): a dependency with a `string.h` of its own hides the system's, first or last on the line. A project that passes today stops with `implicit declaration of function 'strlen'`.
- **Letter case without a probe (`worktrees/p1-ask`, 12:00-12:29 EST).** `Matchinator` as today. Keys fold on Windows alone. A miss asks the disk.
  - Units: 9,243, with the six failures the plan names (`out/key-mac/ask3-units.log`). Contract: 2,624, 0 failures (`out/links/ask3-contract.log`).
  - 18 link projects: today's result in all but `minus_link` (`out/links/ask3-linux.md`).
  - 29 letter-case runs on a folding and a case-keeping volume: as the variant with the probe (`out/key-mac/case-ask3.md` against `case.md`).
  - Odd names, Linux, GCC and Clang (`out/links/odd-linux.md`): tab, `$` and a climb through a link stop compiling twice. In `climb twin` an edit to the header is no longer missed.
  - Speed gate 2 (`out/perf_ask2.txt`, stopped early): large project 13-17% slower. `stackprof` found `HeaderListings#entry`, which makes an index of names for each directory in each search, and now made a second one. Kept with the listing in `IncludePathinator`, it is made once for a build.
  - `ListedPath` now remembers each directory by its text. Same key as the long way for 1,090 odd texts (`trials/mine/same.rb`).
- **`timing`, complete.** Three projects its prototype broke: a dependency's `x.c` chosen over the project's (A), `-:` on a dependency's directory (B), and the release toolchain's list (C). Entries collected apart and appended answer A and B. C is now in the design by name.

## The review's findings (`REPORT_review.md`), 13:00 to 13:20 EST

Each was run here against `next_version` and the two prototypes, by `review_here.sh` and `launch_here.sh`.

| # | Outcome | Evidence |
| --- | --- | --- |
| 1, 5 | Confirmed. Each build makes its own set after its own hooks, frozen until it ends | `out/review1/b1.txt`, `b5.txt` |
| 2, 3 | Confirmed. `PATHS_LIBRARIES` stays as today. Collections work from a copy of `:paths` | `out/review2/b2.txt`, `out/review5/b10.txt` |
| 4 | Confirmed. Only an entry that names nothing as Ceedling loads can stop a build | `out/review5/b8.txt` |
| 6 | Confirmed. `check` and `cppcheck:` stop, exit 1 | `out/review1/b4.txt`, `b5.txt` |
| 7 | Confirmed. `:source` directories join the release toolchain's list, as today | `out/review1/b2.txt` |
| 8 | Confirmed, and wanted (DC-007). Added to "What stops or changes", with a message where both readings exist | `out/review7/c1.txt` |
| 9 | Confirmed as a decision left open. `replace_flattened_config` hands a collection to `redefine` | `out/review6/b10.txt` |
| 10 | Confirmed. B3 keeps one unfrozen set for the run. Tried: the state after B3, and after B5 with today's Dependencies plugin | `out/review-b3/`, `out/review-b4/` |
| 11 | Confirmed. `PathValidator#standardize_paths` applies the rule, and two files of `bin/` join the permissions | `launch_here.sh` |
| 12 | Confirmed. `PathRef.opens?` asks `File.identical?` about the listed file | `out/review3/c1.txt` |
| 13, 18 | Confirmed, and wanted. Both are now in "What stops or changes" | `launch_here.sh` |
| 14 | Confirmed. The second hook of each pair always runs | `out/review1/b4.txt` |
| 15 | Confirmed by reading. The cache compares text, and the prototype now holds one object | `out/review6/b6.txt` |
| 16 | Already in the plan, after the version reviewed | |
| 17, 19, 20 | Taken into the docs table, the messages and the settled points | |

## `verify`'s findings, from 13:34 EST

Run here by `verify_here.sh`, on `trials/verify`.

| # | Outcome |
| --- | --- |
| 1 | Confirmed and fixed. The list is collected whole, as today. Only the directories below the build root that the project's own entries alone give are dropped |
| 2 | Confirmed and fixed. The report plugin keeps the earlier record where nothing was tested |
| 3 | Confirmed. A list without the slow tests can't name one still to come, so that is a row of "What stops or changes", with the block form as the answer. The order is fixed: a file that came since takes its own place |
| 4 | Confirmed and fixed where the command stops anyway: the first error is the last word. Where a pattern matches nothing, a failing hook still gives exit 1, and the table for plugin authors says so |
| 5 | Confirmed. The lists open again ahead of the second hook, an unchanged list is no change, and row 5 says what a change reaches today |
| 6 | Confirmed. Row 7 of "What stops or changes" |
| 7 | Taken. `library_resolver.rb` is in B3 |
| 8 | Taken. `CollectionIndexes` stays, as in the prototype |
| 9 | Taken. `when_collected`, as in the prototype |
| 10 | Confirmed and fixed. Today's message, by `refuse_slip` |
| 11 | Confirmed. A risk in the plan |
| 12, 13, 14, 15, 18, 19 | Taken into the Overview, the commits and the texts |
| 16 | Confirmed and fixed. With neither a file nor an account, the text stays |
| 17 | The prototype now has all five |
| 20 | Confirmed and fixed. `opens?` is false where the directory lists the typed name |

Tiers on the commits before these fixes (8249dc84, 002e416a): contract 2,624 and system 516, 0 failures, for both (`out/tiers/*d-*.log`).

## Final checks, 14:36 to 15:03 EST

On P1a 549141a2 and P1b fc9612da, in `out/final/`.

- **Tiers.** Contract 2,624 and system 516, 0 failures, for both. Units and integration: P1a 16 and 0, all named in the plan. P1b, with the shim (`trials/mine/shim/`), 96 and 8. Of the 96, 22 came from a `settle` the shim lacked, and pass with it. The other 74 and the 8 each have a row in the plan.
- **Letter case, on this Mac** (`out/key-mac/case-final.md`, `v8-final.txt`): as the plan says. `RES-020` is unchanged.
- **Link projects** (`out/links/final-linux.md`): only `minus_link` differs from today.
- **Random projects,** seeds 1 to 320 (`random_here.sh`). P1a: no difference. P1b: 82 differ. `explain.rb` sorts 75. By hand: 27, 59, 178, 252 and 277 are a plugin that takes out a test in `pre_test_build` (row 7), 166 is a test that a hook writes (row 4 of what a user can notice), and 209 is a plugin that appends a directory the list already holds (row 6: a `PathList` holds each once).
- **Seed 234** goes from exit 0 to 1. Today's code gives the same failure on a second clean run.
- **Speed.** P1a's small idle build was 4% slower on Linux. 246 directories were read 595 times, by ten threads at once. With one reader at a time it is 2.2% (45 runs).

## The combined prototype, after the interview (2027-01-01, from 19:58 EST)

`worktrees/p1-both`. Output in `out/both/`.

- **On 0e60d130c:** system 516 and contract 2,624, 0 failures each. Units 104 failures and integration 8, with the new dependencies supplied. 88 of the 104 fail on the two halves alone. The other 16 set `ProjectPaths::WINDOWS` to say whether names fold, which the probe now answers.
- **Three faults found, each mended:**
  - A missing directory was answered "keeps case", and that was remembered (`trials/mine/missing_dir.rb`).
  - `c:/` and `C:/` were two places on Windows (the same script).
  - A test that asks for two links to one source compiled one, and its link failed (`links.md`, `two_variants`; `trials/mine/one_test_two_names.sh`).
- **The launcher** needs no `source:` on `standardize_paths` any more, since `~name` has one rule. Its nine changed examples pass again.
- **On a Mac** other examples fail than on Linux, since its disk folds: 14 that expect case to count. One helper sets the probe's answer for both.
- **Letter case, both Mac disks:** as before the interview, but for three rows, where an entry that names nothing now stops at the point with the same exit code.
- **Link projects:** as the plan's tables say.
- **`verify`'s projects, v1 to v7:** each gives what one of the halves gave, but for `new ~root/…`, which makes a directory `~root` by the one rule, two orders of parallel output, and `..` after a link in two options, which the plan names.
- **Random projects, 1 to 320:** 311 as one of the halves gave. Seeds 59, 78, 190, 196, 241, 262, 275 and 306 hold a link to a test. In 133 a directory and a link to it are one search path in the release too.
- **On b1ca1d9ec, the last prototype** (`out/both/last/`, `out/both/t/`): system 516 and contract 2,624, 0 failures each. Units 95 and integration 8, all among those above. The 45 plugins, 57 harder cases, 64 kinds of entry and the single-file tasks give what P1b alone gave.

## `review2`'s findings, and the mended design (2027-01-01, from 20:42 EST)

`REPORT_review2.md` has 15 findings, 6 of them high. The prototype is `worktrees/p1-both` at 67173bc90, and its output is in `out/both/r2/`. `review2_here.sh` runs the reviewer's scripts, four at a time in two and a half minutes, and `trials/review2/diff.py <directory>` prints only what differs from today.

| Finding | Outcome |
| --- | --- |
| 1, support files | Mended. Lists hold each link, and each is compiled |
| 2, 3, a plugin's edits | Mended in the same way |
| 4, 5, a test below `:source` | Mended in the same way |
| 6, silent warning | Mended. `LinkedFiles` looks beside both links, through headers that are one file, and at macros |
| 7, a link the second hook makes | Mended. The lists differ, so the index is made again |
| 8, the lost notice | Mended. Both links are in the index, so today's notice stays |
| 9, untrue warnings | Mended. They are told where the build picks its files |
| 10, `-:` for a linked source | The result is right. Row 12 of "What stops or changes" |
| 11, `CEEDLING_PROJECT_FILE` | Row 4, and a message of its own |
| 12, joining the halves | Mended, since nothing in P1b carries links any more. `file_finder.rb` joins B4's files |
| 13, the perf gate | One bound for the PR |
| 14, `ceedling new` | Row 5 |
| 15, slow lists with many links | Gone with the second names |

- **Tiers on 67173bc90:** contract 2,624 and system 516, 0 failures each. Units and integration fail only what failed before. 25 more unit failures in `units.log` are two specs that lacked the new dependency, since the shim's copy had failed. With it, all 25 pass.
- **Link projects:** every difference from today is one the plan names. `src_is_test`, `headers_beside` and `two_headers` are back to today's results.
- **Random projects, 1 to 320:** 316 as one of the halves gave. Seeds 190, 241, 262 and 306 hold a link to a test that `test:all` leaves out.

## `verify2`'s findings (2027-01-01, from 21:29 EST)

`REPORT_verify2.md` has 7 new findings, 1 high. The prototype is at a92c449bc, in `prototype.bundle` (ref `HEAD`, on 5de7bdd2), and its output is in `out/both/r3/`. `verify2_here.sh` runs the scripts in under two minutes.

| Finding | Outcome |
| --- | --- |
| 1, a release loses code silently | Mended. `LinkedFiles` reads names by `QuotedIncludes.paths( …, probes: true )`. Eight of 46 sources still differ without a warning: `__FILE__` and its kin, and rare spellings, which the plan names |
| 2, old results of a left-out test | Mended for `summary`. `TestInvoker` deletes them. Coverage data stays until `clobber`, as today for any test taken out (`trials/verify2/mine_gcov_gone.sh`) |
| 3, untrue warnings | Mended. Each name is looked up in the release's search paths too |
| 4, rows missing from "What stops or changes" | Rows 2, 12 and 13 |
| 5, the fuzz spec | One direction: where the reference differs, `LinkedFiles` warns |
| 6, `collection_index.rb` | In the checklist and in A2 |
| 7, `header_search.rb:215` | In the checklist and in A2 |

- **Changed after the trials were written:** `sources` takes `search:`, so `01_walk_matrix.rb` and `07_index_and_many.rb` pass it. `01` stops at its one Clang case in the container, which has no Clang, and goes on.
- **Tiers:** contract 2,624 and system 516, 0 failures. Units fail 95, as before. Integration is unchanged.
- **Speed** was measured at 67173bc90 and not again. What changed since runs only where two listed files are one.
- **The prototype lacks** most of P1a's messages, as before.
