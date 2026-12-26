Status: partial

# Campaign: generated projects with Partials, master against the branch

An early push after the first 300 projects. A longer run is under way and will replace this.

**So far, nothing that builds on master stops on the branch, and none compiles or reads another file.** 109 of the 300 projects build on master. All 109 build on the branch with equal test counts, byte-equal objects and equal `.d` files.

| Of 300 projects (seeds 101 and 102, GCC 13) | |
| --- | ---: |
| Build on both, equal | 109 |
| Master fails, the branch builds and every value is right | 36 |
| Master fails, the branch builds, and a test fails on a wrong value | 3 |
| Fail on both | 152 |

**The 3 wrong values come from a fault master has too.** A header's `#if` asks for a macro that the module's source gets from another header first. A Partial takes the side the header has when read alone. A project of one module shows it on master in all four values of `:use_test_preprocessor`. The branch now builds projects where master stopped before anyone could see it.

**The planted fault is caught.** With the `#error` lines out of the second form, 4 of 100 projects build and the test reads another variable than the code. The branch as it is stops all 4.

The generator, runner and shrinker are in `trial/campaign/`.
