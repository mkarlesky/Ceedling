# =========================================================================
#   Ceedling - Test-Centered Build System for C
#   ThrowTheSwitch.org
#   Copyright (c) 2010-26 Mike Karlesky, Mark VanderVoord, & Greg Williams
#   SPDX-License-Identifier: MIT
# =========================================================================

namespace TEST_SYM do
  # Use rules to increase efficiency for large projects (instead of iterating through all sources and creating defined tasks)
  rule(/^#{TEST_TASK_ROOT}\S+$/) do |task|
    name = TestTaskName.test_name( task.name, root: TEST_TASK_ROOT )
    # A tie stops here. A miss is looked for again once the hooks have run.
    @ceedling[:file_finder].preview_test_file( name )
    # Do essential Rake-based set up
    @ceedling[:rake_wrapper][:prepare].invoke

    # Execute the test task
    @ceedling[:test_invoker].setup_and_invoke(tests: -> { [@ceedling[:file_finder].find_test_file_from_name( name )] }, options: [])
  end
end
