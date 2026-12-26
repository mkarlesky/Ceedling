Status: partial

# Campaign: generated projects with Partials, master against the branch

An early push, after 1,500 of about 3,000 projects. **Nothing that builds on master has stopped, but the branch can pass wrongly where master stopped.**

- **550 projects build on master, and all 550 build on the branch** with equal test counts, equal objects and equal reads.
- **Master fails 233 more that the branch builds.** In 220 every value, function body and variable address is right. In 13 a test fails on a wrong value.
- **Following those 13 led to three wrong passes.** Each has a small project in `trial/campaign/findings/`, which `trial/run.rb` runs. Prints in them show the fault.

| Project | On the branch, with a passing test |
| --- | --- |
| `left_out_returns.yml` | `led.h` is found only by the compiler's search and gives storage, so the second form leaves it out. It comes back through another tested module's real header, with no `#error`. The test resets one `led_count`, the code counts in another |
| `mixed_*.yml` | One file compiles with the first form, which has no `#error`, and calls the real function in place of its mock, or its own copy of a `static`. Another file needs the second form, which is all that stopped master. Without that other file, master passes wrongly too |
| `two_sizes.yml` | The test reads the real header's type after the macro its `#if` asks for. The Partial holds the type the header has alone. The code writes at offset 4 and the test reads at 64 |

A planted fault, the `#error` lines out, is caught. The final report will replace this one.
