## Before the hooks of a build
| Reads | Phase | Collection, and how | Done by then | Site | Seen with |
| --- | --- | --- | --- | --- | --- |
| 31 | .rake load dependencies.rake | `collection_all_headers` hash | nothing | `plugins/dependencies/lib/dependencies.rb:154 add_headers_and_sources` | all: clean; all: clobber; all: cppcheck:a.c and 28 more |
| 30 | .rake load dependencies.rake | `collection_all_headers` hash | pre_build | `plugins/dependencies/lib/dependencies.rb:154 add_headers_and_sources` | all: gcov:a; all: gcov:all; all: gcov:path[test] and 27 more |
| 31 | .rake load dependencies.rake | `collection_all_source` hash | nothing | `plugins/dependencies/lib/dependencies.rb:158 block in add_headers_and_sources` | all: clean; all: clobber; all: cppcheck:a.c and 28 more |
| 30 | .rake load dependencies.rake | `collection_all_source` hash | pre_build | `plugins/dependencies/lib/dependencies.rb:158 block in add_headers_and_sources` | all: gcov:a; all: gcov:all; all: gcov:path[test] and 27 more |
| 31 | .rake load dependencies.rake | `collection_all_tests` hash | nothing | `plugins/dependencies/lib/dependencies.rb:357 source_files` | all: clean; all: clobber; all: cppcheck:a.c and 28 more |
| 30 | .rake load dependencies.rake | `collection_all_tests` hash | pre_build | `plugins/dependencies/lib/dependencies.rb:357 source_files` | all: gcov:a; all: gcov:all; all: gcov:path[test] and 27 more |
| 31 | .rake load dependencies.rake | `collection_existing_test_build_input` hash | nothing | `plugins/dependencies/lib/dependencies.rb:158 block in add_headers_and_sources` | all: clean; all: clobber; all: cppcheck:a.c and 28 more |
| 30 | .rake load dependencies.rake | `collection_existing_test_build_input` hash | pre_build | `plugins/dependencies/lib/dependencies.rb:158 block in add_headers_and_sources` | all: gcov:a; all: gcov:all; all: gcov:path[test] and 27 more |
| 31 | .rake load dependencies.rake | `collection_paths_include` hash | nothing | `plugins/dependencies/lib/dependencies.rb:346 replace_added` | all: clean; all: clobber; all: cppcheck:a.c and 28 more |
| 31 | .rake load dependencies.rake | `collection_paths_include` hash | nothing | `plugins/dependencies/lib/dependencies.rb:348 replace_added` | all: clean; all: clobber; all: cppcheck:a.c and 28 more |
| 30 | .rake load dependencies.rake | `collection_paths_include` hash | pre_build | `plugins/dependencies/lib/dependencies.rb:346 replace_added` | all: gcov:a; all: gcov:all; all: gcov:path[test] and 27 more |
| 30 | .rake load dependencies.rake | `collection_paths_include` hash | pre_build | `plugins/dependencies/lib/dependencies.rb:348 replace_added` | all: gcov:a; all: gcov:all; all: gcov:path[test] and 27 more |
| 31 | .rake load dependencies.rake | `collection_paths_release_toolchain_include` hash | nothing | `plugins/dependencies/lib/dependencies.rb:346 replace_added` | all: clean; all: clobber; all: cppcheck:a.c and 28 more |
| 31 | .rake load dependencies.rake | `collection_paths_release_toolchain_include` hash | nothing | `plugins/dependencies/lib/dependencies.rb:348 replace_added` | all: clean; all: clobber; all: cppcheck:a.c and 28 more |
| 30 | .rake load dependencies.rake | `collection_paths_release_toolchain_include` hash | pre_build | `plugins/dependencies/lib/dependencies.rb:346 replace_added` | all: gcov:a; all: gcov:all; all: gcov:path[test] and 27 more |
| 30 | .rake load dependencies.rake | `collection_paths_release_toolchain_include` hash | pre_build | `plugins/dependencies/lib/dependencies.rb:348 replace_added` | all: gcov:a; all: gcov:all; all: gcov:path[test] and 27 more |
| 31 | .rake load dependencies.rake | `collection_paths_source_and_include` hash | nothing | `plugins/dependencies/lib/dependencies.rb:346 replace_added` | all: clean; all: clobber; all: cppcheck:a.c and 28 more |
| 31 | .rake load dependencies.rake | `collection_paths_source_and_include` hash | nothing | `plugins/dependencies/lib/dependencies.rb:348 replace_added` | all: clean; all: clobber; all: cppcheck:a.c and 28 more |
| 30 | .rake load dependencies.rake | `collection_paths_source_and_include` hash | pre_build | `plugins/dependencies/lib/dependencies.rb:346 replace_added` | all: gcov:a; all: gcov:all; all: gcov:path[test] and 27 more |
| 30 | .rake load dependencies.rake | `collection_paths_source_and_include` hash | pre_build | `plugins/dependencies/lib/dependencies.rb:348 replace_added` | all: gcov:a; all: gcov:all; all: gcov:path[test] and 27 more |
| 31 | .rake load dependencies.rake | `collection_paths_test_support_source_include` hash | nothing | `plugins/dependencies/lib/dependencies.rb:346 replace_added` | all: clean; all: clobber; all: cppcheck:a.c and 28 more |
| 31 | .rake load dependencies.rake | `collection_paths_test_support_source_include` hash | nothing | `plugins/dependencies/lib/dependencies.rb:348 replace_added` | all: clean; all: clobber; all: cppcheck:a.c and 28 more |
| 30 | .rake load dependencies.rake | `collection_paths_test_support_source_include` hash | pre_build | `plugins/dependencies/lib/dependencies.rb:346 replace_added` | all: gcov:a; all: gcov:all; all: gcov:path[test] and 27 more |
| 30 | .rake load dependencies.rake | `collection_paths_test_support_source_include` hash | pre_build | `plugins/dependencies/lib/dependencies.rb:348 replace_added` | all: gcov:a; all: gcov:all; all: gcov:path[test] and 27 more |
| 31 | .rake load dependencies.rake | `collection_paths_test_support_source_include_vendor` hash | nothing | `plugins/dependencies/lib/dependencies.rb:346 replace_added` | all: clean; all: clobber; all: cppcheck:a.c and 28 more |
| 31 | .rake load dependencies.rake | `collection_paths_test_support_source_include_vendor` hash | nothing | `plugins/dependencies/lib/dependencies.rb:348 replace_added` | all: clean; all: clobber; all: cppcheck:a.c and 28 more |
| 30 | .rake load dependencies.rake | `collection_paths_test_support_source_include_vendor` hash | pre_build | `plugins/dependencies/lib/dependencies.rb:346 replace_added` | all: gcov:a; all: gcov:all; all: gcov:path[test] and 27 more |
| 30 | .rake load dependencies.rake | `collection_paths_test_support_source_include_vendor` hash | pre_build | `plugins/dependencies/lib/dependencies.rb:348 replace_added` | all: gcov:a; all: gcov:all; all: gcov:path[test] and 27 more |
| 31 | .rake load dependencies.rake | `collection_release_build_input` hash | nothing | `plugins/dependencies/lib/dependencies.rb:158 block in add_headers_and_sources` | all: clean; all: clobber; all: cppcheck:a.c and 28 more |
| 30 | .rake load dependencies.rake | `collection_release_build_input` hash | pre_build | `plugins/dependencies/lib/dependencies.rb:158 block in add_headers_and_sources` | all: gcov:a; all: gcov:all; all: gcov:path[test] and 27 more |
| 1 | hook summary gcov | `collection_all_tests` constant | nothing | `plugins/gcov/lib/gcov.rb:352 summary` | all: summary |
| 2 | hook summary report_tests_gtestlike_stdout | `collection_all_tests` constant | nothing | `plugins/report_tests_stdout_plugin.rb:69 summary` | all: summary; report_tests_gtestlike_stdout: summary |
| 2 | hook summary report_tests_ide_stdout | `collection_all_tests` constant | nothing | `plugins/report_tests_stdout_plugin.rb:69 summary` | all: summary; report_tests_ide_stdout: summary |
| 2 | hook summary report_tests_log_factory | `collection_all_tests` constant | nothing | `plugins/report_tests_log_factory/lib/report_tests_log_factory.rb:82 summary` | all: summary; report_tests_log_factory: summary |
| 2 | hook summary report_tests_pretty_stdout | `collection_all_tests` constant | nothing | `plugins/report_tests_stdout_plugin.rb:69 summary` | all: summary; report_tests_pretty_stdout: summary |
| 367 | load | `collection_build_roots` accessor | nothing | `lib/ceedling/filesystem/file_path_utils.rb:240 build_roots` | all: clean; all: clobber; all: cppcheck:a.c and 364 more |
| 60 | plugin setup cppcheck | `collection_paths_cppcheck` hash | nothing | `plugins/cppcheck/lib/cppcheck.rb:248 collect_suppressions` | all: clean; all: clobber; all: cppcheck:a.c and 57 more |
| 2 | rule proc | `collection_all_source` accessor | nothing | `lib/ceedling/filesystem/file_finder.rb:284 find_source_file` | all: cppcheck:a.c; cppcheck: cppcheck:a.c |
| 19 | rule proc | `collection_all_source` accessor | pre_build | `lib/ceedling/filesystem/file_finder.rb:284 find_source_file` | all: release:compile:a.c; beep: release:compile:a.c; command_hooks: release:compile:a.c and 16 more |
| 44 | rule proc | `collection_all_tests` accessor | pre_build | `lib/ceedling/filesystem/file_finder.rb:88 find_test_file_from_name` | all: gcov:a; all: gen:test_runner:a; all: sanitize:a and 41 more |
| 19 | task body | `collection_all_assembly` constant | nothing | `lib/ceedling/rakefiles/base/tasks_filesystem.rake:105 const_get` | all: files:test files:source files:header files:support files:assembly; beep: files:test files:source files:header files:support files:assembly; command_hooks: files:test files:source files:header files:support files:assembly and 16 more |
| 2 | task body | `collection_all_cppcheck` constant | nothing | `plugins/cppcheck/cppcheck.rake:53 block (2 levels) in <top (required)>` | all: files:cppcheck; cppcheck: files:cppcheck |
| 4 | task body | `collection_all_cppcheck` constant | nothing | `plugins/cppcheck/lib/cppcheck.rb:330 build_common_opts` | all: cppcheck:a.c; all: cppcheck:all; cppcheck: cppcheck:a.c and 1 more |
| 19 | task body | `collection_all_headers` constant | nothing | `lib/ceedling/rakefiles/base/tasks_filesystem.rake:105 const_get` | all: files:test files:source files:header files:support files:assembly; beep: files:test files:source files:header files:support files:assembly; command_hooks: files:test files:source files:header files:support files:assembly and 16 more |
| 4 | task body | `collection_all_headers` hash | nothing | `plugins/dependencies/lib/dependencies.rb:154 add_headers_and_sources` | all: dependencies:fetch; all: dependencies:make; dependencies: dependencies:fetch and 1 more |
| 2 | task body | `collection_all_headers` hash | nothing | `plugins/module_generator/lib/module_generator_project.rb:31 block in same_named` | all: module:create[x]; module_generator: module:create[x] |
| 30 | task body | `collection_all_headers` hash | pre_build+prepare | `plugins/dependencies/lib/dependencies.rb:154 add_headers_and_sources` | all: gcov:a; all: gcov:all; all: gcov:path[test] and 27 more |
| 19 | task body | `collection_all_source` constant | nothing | `lib/ceedling/rakefiles/base/tasks_filesystem.rake:105 const_get` | all: files:test files:source files:header files:support files:assembly; beep: files:test files:source files:header files:support files:assembly; command_hooks: files:test files:source files:header files:support files:assembly and 16 more |
| 4 | task body | `collection_all_source` hash | nothing | `plugins/dependencies/lib/dependencies.rb:158 block in add_headers_and_sources` | all: dependencies:fetch; all: dependencies:make; dependencies: dependencies:fetch and 1 more |
| 2 | task body | `collection_all_source` hash | nothing | `plugins/module_generator/lib/module_generator_project.rb:31 block in same_named` | all: module:create[x]; module_generator: module:create[x] |
| 30 | task body | `collection_all_source` hash | pre_build+prepare | `plugins/dependencies/lib/dependencies.rb:158 block in add_headers_and_sources` | all: gcov:a; all: gcov:all; all: gcov:path[test] and 27 more |
| 19 | task body | `collection_all_support` constant | nothing | `lib/ceedling/rakefiles/base/tasks_filesystem.rake:105 const_get` | all: files:test files:source files:header files:support files:assembly; beep: files:test files:source files:header files:support files:assembly; command_hooks: files:test files:source files:header files:support files:assembly and 16 more |
| 19 | task body | `collection_all_tests` constant | nothing | `lib/ceedling/rakefiles/base/tasks_filesystem.rake:105 const_get` | all: files:test files:source files:header files:support files:assembly; beep: files:test files:source files:header files:support files:assembly; command_hooks: files:test files:source files:header files:support files:assembly and 16 more |
| 59 | task body | `collection_all_tests` constant | pre_build+prepare | `lib/ceedling/rakefiles/tests/tasks_tests.rake:18 block (2 levels) in <top (required)>` | all: test:all; all: test:all clean; all: test:all gcov:all and 56 more |
| 19 | task body | `collection_all_tests` constant | pre_build+prepare | `lib/ceedling/rakefiles/tests/tasks_tests.rake:40 block (2 levels) in <top (required)>` | all: test:pattern[a]; beep: test:pattern[a]; command_hooks: test:pattern[a] and 16 more |
| 19 | task body | `collection_all_tests` constant | pre_build+prepare | `lib/ceedling/rakefiles/tests/tasks_tests.rake:53 block (2 levels) in <top (required)>` | all: test:path[test]; beep: test:path[test]; command_hooks: test:path[test] and 16 more |
| 19 | task body | `collection_all_tests` constant | pre_build+prepare | `lib/ceedling/rakefiles/tests/tasks_tests_generate.rake:23 block (2 levels) in <top (required)>` | all: gen:mocks:all; beep: gen:mocks:all; command_hooks: gen:mocks:all and 16 more |
| 2 | task body | `collection_all_tests` constant | pre_build+prepare | `plugins/gcov/gcov.rake:30 block (2 levels) in <top (required)>` | all: gcov:all; gcov: gcov:all |
| 2 | task body | `collection_all_tests` constant | pre_build+prepare | `plugins/gcov/gcov.rake:58 block (2 levels) in <top (required)>` | all: gcov:pattern[a]; gcov: gcov:pattern[a] |
| 2 | task body | `collection_all_tests` constant | pre_build+prepare | `plugins/gcov/gcov.rake:73 block (2 levels) in <top (required)>` | all: gcov:path[test]; gcov: gcov:path[test] |
| 2 | task body | `collection_all_tests` constant | pre_build+prepare | `plugins/sanitize/sanitize.rake:44 block (2 levels) in <top (required)>` | all: sanitize:all; sanitize: sanitize:all |
| 2 | task body | `collection_all_tests` constant | pre_build+prepare | `plugins/sanitize/sanitize.rake:64 block (2 levels) in <top (required)>` | all: sanitize:pattern[a]; sanitize: sanitize:pattern[a] |
| 2 | task body | `collection_all_tests` constant | pre_build+prepare | `plugins/valgrind/valgrind.rake:45 block (2 levels) in <top (required)>` | all: valgrind:all; valgrind: valgrind:all |
| 4 | task body | `collection_all_tests` hash | nothing | `plugins/dependencies/lib/dependencies.rb:357 source_files` | all: dependencies:fetch; all: dependencies:make; dependencies: dependencies:fetch and 1 more |
| 2 | task body | `collection_all_tests` hash | nothing | `plugins/module_generator/lib/module_generator_project.rb:31 block in same_named` | all: module:create[x]; module_generator: module:create[x] |
| 30 | task body | `collection_all_tests` hash | pre_build+prepare | `plugins/dependencies/lib/dependencies.rb:357 source_files` | all: gcov:a; all: gcov:all; all: gcov:path[test] and 27 more |
| 4 | task body | `collection_existing_test_build_input` hash | nothing | `plugins/dependencies/lib/dependencies.rb:158 block in add_headers_and_sources` | all: dependencies:fetch; all: dependencies:make; dependencies: dependencies:fetch and 1 more |
| 30 | task body | `collection_existing_test_build_input` hash | pre_build+prepare | `plugins/dependencies/lib/dependencies.rb:158 block in add_headers_and_sources` | all: gcov:a; all: gcov:all; all: gcov:path[test] and 27 more |
| 2 | task body | `collection_paths_cppcheck` constant | nothing | `lib/ceedling/rakefiles/base/tasks_filesystem.rake:86 const_get` | all: paths:cppcheck; cppcheck: paths:cppcheck |
| 19 | task body | `collection_paths_include` constant | nothing | `lib/ceedling/rakefiles/base/tasks_filesystem.rake:86 const_get` | all: paths:test paths:source paths:include paths:support; beep: paths:test paths:source paths:include paths:support; command_hooks: paths:test paths:source paths:include paths:support and 16 more |
| 2 | task body | `collection_paths_include` constant | nothing | `plugins/cppcheck/lib/cppcheck.rb:63 generate_reports` | all: cppcheck:all; cppcheck: cppcheck:all |
| 2 | task body | `collection_paths_include` constant | nothing | `plugins/cppcheck/lib/cppcheck.rb:99 analyze_file` | all: cppcheck:a.c; cppcheck: cppcheck:a.c |
| 4 | task body | `collection_paths_include` hash | nothing | `plugins/dependencies/lib/dependencies.rb:346 replace_added` | all: dependencies:fetch; all: dependencies:make; dependencies: dependencies:fetch and 1 more |
| 4 | task body | `collection_paths_include` hash | nothing | `plugins/dependencies/lib/dependencies.rb:348 replace_added` | all: dependencies:fetch; all: dependencies:make; dependencies: dependencies:fetch and 1 more |
| 6 | task body | `collection_paths_include` hash | nothing | `plugins/module_generator/lib/module_generator_options.rb:116 collections` | all: module:create[x]; all: module:destroy[x]; all: module:stub[a] and 3 more |
| 30 | task body | `collection_paths_include` hash | pre_build+prepare | `plugins/dependencies/lib/dependencies.rb:346 replace_added` | all: gcov:a; all: gcov:all; all: gcov:path[test] and 27 more |
| 30 | task body | `collection_paths_include` hash | pre_build+prepare | `plugins/dependencies/lib/dependencies.rb:348 replace_added` | all: gcov:a; all: gcov:all; all: gcov:path[test] and 27 more |
| 4 | task body | `collection_paths_release_toolchain_include` hash | nothing | `plugins/dependencies/lib/dependencies.rb:346 replace_added` | all: dependencies:fetch; all: dependencies:make; dependencies: dependencies:fetch and 1 more |
| 4 | task body | `collection_paths_release_toolchain_include` hash | nothing | `plugins/dependencies/lib/dependencies.rb:348 replace_added` | all: dependencies:fetch; all: dependencies:make; dependencies: dependencies:fetch and 1 more |
| 30 | task body | `collection_paths_release_toolchain_include` hash | pre_build+prepare | `plugins/dependencies/lib/dependencies.rb:346 replace_added` | all: gcov:a; all: gcov:all; all: gcov:path[test] and 27 more |
| 30 | task body | `collection_paths_release_toolchain_include` hash | pre_build+prepare | `plugins/dependencies/lib/dependencies.rb:348 replace_added` | all: gcov:a; all: gcov:all; all: gcov:path[test] and 27 more |
| 19 | task body | `collection_paths_source` constant | nothing | `lib/ceedling/rakefiles/base/tasks_filesystem.rake:86 const_get` | all: paths:test paths:source paths:include paths:support; beep: paths:test paths:source paths:include paths:support; command_hooks: paths:test paths:source paths:include paths:support and 16 more |
| 2 | task body | `collection_paths_source` constant | nothing | `plugins/cppcheck/lib/cppcheck.rb:64 generate_reports` | all: cppcheck:all; cppcheck: cppcheck:all |
| 6 | task body | `collection_paths_source` hash | nothing | `plugins/module_generator/lib/module_generator_options.rb:113 collections` | all: module:create[x]; all: module:destroy[x]; all: module:stub[a] and 3 more |
| 4 | task body | `collection_paths_source_and_include` hash | nothing | `plugins/dependencies/lib/dependencies.rb:346 replace_added` | all: dependencies:fetch; all: dependencies:make; dependencies: dependencies:fetch and 1 more |
| 4 | task body | `collection_paths_source_and_include` hash | nothing | `plugins/dependencies/lib/dependencies.rb:348 replace_added` | all: dependencies:fetch; all: dependencies:make; dependencies: dependencies:fetch and 1 more |
| 30 | task body | `collection_paths_source_and_include` hash | pre_build+prepare | `plugins/dependencies/lib/dependencies.rb:346 replace_added` | all: gcov:a; all: gcov:all; all: gcov:path[test] and 27 more |
| 30 | task body | `collection_paths_source_and_include` hash | pre_build+prepare | `plugins/dependencies/lib/dependencies.rb:348 replace_added` | all: gcov:a; all: gcov:all; all: gcov:path[test] and 27 more |
| 19 | task body | `collection_paths_support` constant | nothing | `lib/ceedling/rakefiles/base/tasks_filesystem.rake:86 const_get` | all: paths:test paths:source paths:include paths:support; beep: paths:test paths:source paths:include paths:support; command_hooks: paths:test paths:source paths:include paths:support and 16 more |
| 19 | task body | `collection_paths_test` constant | nothing | `lib/ceedling/rakefiles/base/tasks_filesystem.rake:86 const_get` | all: paths:test paths:source paths:include paths:support; beep: paths:test paths:source paths:include paths:support; command_hooks: paths:test paths:source paths:include paths:support and 16 more |
| 6 | task body | `collection_paths_test` hash | nothing | `plugins/module_generator/lib/module_generator_options.rb:117 collections` | all: module:create[x]; all: module:destroy[x]; all: module:stub[a] and 3 more |
| 4 | task body | `collection_paths_test_support_source_include` hash | nothing | `plugins/dependencies/lib/dependencies.rb:346 replace_added` | all: dependencies:fetch; all: dependencies:make; dependencies: dependencies:fetch and 1 more |
| 4 | task body | `collection_paths_test_support_source_include` hash | nothing | `plugins/dependencies/lib/dependencies.rb:348 replace_added` | all: dependencies:fetch; all: dependencies:make; dependencies: dependencies:fetch and 1 more |
| 30 | task body | `collection_paths_test_support_source_include` hash | pre_build+prepare | `plugins/dependencies/lib/dependencies.rb:346 replace_added` | all: gcov:a; all: gcov:all; all: gcov:path[test] and 27 more |
| 30 | task body | `collection_paths_test_support_source_include` hash | pre_build+prepare | `plugins/dependencies/lib/dependencies.rb:348 replace_added` | all: gcov:a; all: gcov:all; all: gcov:path[test] and 27 more |
| 4 | task body | `collection_paths_test_support_source_include_vendor` hash | nothing | `plugins/dependencies/lib/dependencies.rb:346 replace_added` | all: dependencies:fetch; all: dependencies:make; dependencies: dependencies:fetch and 1 more |
| 4 | task body | `collection_paths_test_support_source_include_vendor` hash | nothing | `plugins/dependencies/lib/dependencies.rb:348 replace_added` | all: dependencies:fetch; all: dependencies:make; dependencies: dependencies:fetch and 1 more |
| 30 | task body | `collection_paths_test_support_source_include_vendor` hash | pre_build+prepare | `plugins/dependencies/lib/dependencies.rb:346 replace_added` | all: gcov:a; all: gcov:all; all: gcov:path[test] and 27 more |
| 30 | task body | `collection_paths_test_support_source_include_vendor` hash | pre_build+prepare | `plugins/dependencies/lib/dependencies.rb:348 replace_added` | all: gcov:a; all: gcov:all; all: gcov:path[test] and 27 more |
| 4 | task body | `collection_release_build_input` hash | nothing | `plugins/dependencies/lib/dependencies.rb:158 block in add_headers_and_sources` | all: dependencies:fetch; all: dependencies:make; dependencies: dependencies:fetch and 1 more |
| 30 | task body | `collection_release_build_input` hash | pre_build+prepare | `plugins/dependencies/lib/dependencies.rb:158 block in add_headers_and_sources` | all: gcov:a; all: gcov:all; all: gcov:path[test] and 27 more |

## Every site
lib/ceedling/filesystem/file_finder.rb:179 find_build_input_file  collection_vendor_framework_sources
lib/ceedling/filesystem/file_finder.rb:184 find_build_input_file  collection_existing_test_build_input
lib/ceedling/filesystem/file_finder.rb:284 find_source_file  collection_all_source
lib/ceedling/filesystem/file_finder.rb:303 find_compiled_input  collection_existing_test_build_input
lib/ceedling/filesystem/file_finder.rb:303 find_compiled_input  collection_release_build_input
lib/ceedling/filesystem/file_finder.rb:397 block in test_files_by_name  collection_all_tests
lib/ceedling/filesystem/file_finder.rb:503 header_root_relative_query  collection_mirror_roots_include
lib/ceedling/filesystem/file_finder.rb:71 resolve_mock  collection_mirror_roots_headers
lib/ceedling/filesystem/file_finder.rb:88 find_test_file_from_name  collection_all_tests
lib/ceedling/filesystem/file_path_utils.rb:240 build_roots  collection_build_roots
lib/ceedling/includes/include_pathinator.rb:135 block in augment_environment_header_files  collection_all_headers
lib/ceedling/includes/include_pathinator.rb:151 collect_test_include_paths  collection_paths_test
lib/ceedling/includes/include_pathinator.rb:68 validate_header_files_collection  collection_all_headers
lib/ceedling/rakefiles/base/tasks_filesystem.rake:105 const_get  collection_all_assembly
lib/ceedling/rakefiles/base/tasks_filesystem.rake:105 const_get  collection_all_headers
lib/ceedling/rakefiles/base/tasks_filesystem.rake:105 const_get  collection_all_source
lib/ceedling/rakefiles/base/tasks_filesystem.rake:105 const_get  collection_all_support
lib/ceedling/rakefiles/base/tasks_filesystem.rake:105 const_get  collection_all_tests
lib/ceedling/rakefiles/base/tasks_filesystem.rake:86 const_get  collection_paths_cppcheck
lib/ceedling/rakefiles/base/tasks_filesystem.rake:86 const_get  collection_paths_include
lib/ceedling/rakefiles/base/tasks_filesystem.rake:86 const_get  collection_paths_source
lib/ceedling/rakefiles/base/tasks_filesystem.rake:86 const_get  collection_paths_support
lib/ceedling/rakefiles/base/tasks_filesystem.rake:86 const_get  collection_paths_test
lib/ceedling/rakefiles/tests/tasks_tests.rake:18 block (2 levels) in <top (required)>  collection_all_tests
lib/ceedling/rakefiles/tests/tasks_tests.rake:40 block (2 levels) in <top (required)>  collection_all_tests
lib/ceedling/rakefiles/tests/tasks_tests.rake:53 block (2 levels) in <top (required)>  collection_all_tests
lib/ceedling/rakefiles/tests/tasks_tests_generate.rake:23 block (2 levels) in <top (required)>  collection_all_tests
lib/ceedling/release_invoker/release_build_planner.rb:41 plan  collection_release_artifact_extra_link_objects
lib/ceedling/release_invoker/release_build_planner.rb:41 plan  collection_release_build_input
lib/ceedling/release_invoker/release_build_planner.rb:51 plan  collection_paths_include
lib/ceedling/test_invoker/test_build_executor.rb:1734 tailor_search_paths  collection_all_support
lib/ceedling/test_invoker/test_build_executor.rb:1746 unity_search_paths  collection_paths_support
lib/ceedling/test_invoker/test_build_executor.rb:1750 cmock_search_paths  collection_paths_support
lib/ceedling/test_invoker/test_build_executor.rb:1760 support_file_search_paths  collection_paths_support
lib/ceedling/test_invoker/test_build_planner.rb:162 block in stage_determine_artifacts  collection_all_support
lib/ceedling/test_invoker/test_build_planner.rb:282 extract_sources  collection_all_support
lib/ceedling/test_invoker/test_build_validations.rb:23 validate_unique_test_names!  collection_all_tests
lib/ceedling/test_invoker/test_search_paths.rb:68 configured_paths  collection_paths_support
lib/ceedling/test_invoker/test_search_paths.rb:69 configured_paths  collection_paths_include
lib/ceedling/test_invoker/test_search_paths.rb:70 configured_paths  collection_paths_libraries
lib/ceedling/test_invoker/test_search_paths.rb:71 configured_paths  collection_paths_vendor
lib/ceedling/test_invoker/test_search_paths.rb:72 configured_paths  collection_paths_test_toolchain_include
plugins/cppcheck/cppcheck.rake:53 block (2 levels) in <top (required)>  collection_all_cppcheck
plugins/cppcheck/lib/cppcheck.rb:248 collect_suppressions  collection_paths_cppcheck
plugins/cppcheck/lib/cppcheck.rb:330 build_common_opts  collection_all_cppcheck
plugins/cppcheck/lib/cppcheck.rb:63 generate_reports  collection_paths_include
plugins/cppcheck/lib/cppcheck.rb:64 generate_reports  collection_paths_source
plugins/cppcheck/lib/cppcheck.rb:99 analyze_file  collection_paths_include
plugins/dependencies/lib/dependencies.rb:154 add_headers_and_sources  collection_all_headers
plugins/dependencies/lib/dependencies.rb:158 block in add_headers_and_sources  collection_all_source
plugins/dependencies/lib/dependencies.rb:158 block in add_headers_and_sources  collection_existing_test_build_input
plugins/dependencies/lib/dependencies.rb:158 block in add_headers_and_sources  collection_release_build_input
plugins/dependencies/lib/dependencies.rb:346 replace_added  collection_paths_include
plugins/dependencies/lib/dependencies.rb:346 replace_added  collection_paths_release_toolchain_include
plugins/dependencies/lib/dependencies.rb:346 replace_added  collection_paths_source_and_include
plugins/dependencies/lib/dependencies.rb:346 replace_added  collection_paths_test_support_source_include
plugins/dependencies/lib/dependencies.rb:346 replace_added  collection_paths_test_support_source_include_vendor
plugins/dependencies/lib/dependencies.rb:348 replace_added  collection_paths_include
plugins/dependencies/lib/dependencies.rb:348 replace_added  collection_paths_release_toolchain_include
plugins/dependencies/lib/dependencies.rb:348 replace_added  collection_paths_source_and_include
plugins/dependencies/lib/dependencies.rb:348 replace_added  collection_paths_test_support_source_include
plugins/dependencies/lib/dependencies.rb:348 replace_added  collection_paths_test_support_source_include_vendor
plugins/dependencies/lib/dependencies.rb:357 source_files  collection_all_tests
plugins/gcov/gcov.rake:30 block (2 levels) in <top (required)>  collection_all_tests
plugins/gcov/gcov.rake:38 block (2 levels) in <top (required)>  collection_all_source
plugins/gcov/gcov.rake:58 block (2 levels) in <top (required)>  collection_all_tests
plugins/gcov/gcov.rake:73 block (2 levels) in <top (required)>  collection_all_tests
plugins/gcov/lib/gcov.rb:352 summary  collection_all_tests
plugins/gcov/lib/gcov_reportinator.rb:64 build_exclusion_data  collection_paths_test
plugins/gcov/lib/gcov_reportinator.rb:65 build_exclusion_data  collection_paths_support
plugins/gcov/lib/gcovr_reportinator.rb:501 collect_gcovr_opts  collection_paths_source
plugins/module_generator/lib/module_generator_options.rb:113 collections  collection_paths_source
plugins/module_generator/lib/module_generator_options.rb:116 collections  collection_paths_include
plugins/module_generator/lib/module_generator_options.rb:117 collections  collection_paths_test
plugins/module_generator/lib/module_generator_project.rb:31 block in same_named  collection_all_headers
plugins/module_generator/lib/module_generator_project.rb:31 block in same_named  collection_all_source
plugins/module_generator/lib/module_generator_project.rb:31 block in same_named  collection_all_tests
plugins/report_tests_log_factory/lib/report_tests_log_factory.rb:82 summary  collection_all_tests
plugins/report_tests_stdout_plugin.rb:69 summary  collection_all_tests
plugins/sanitize/sanitize.rake:44 block (2 levels) in <top (required)>  collection_all_tests
plugins/sanitize/sanitize.rake:64 block (2 levels) in <top (required)>  collection_all_tests
plugins/valgrind/valgrind.rake:45 block (2 levels) in <top (required)>  collection_all_tests
