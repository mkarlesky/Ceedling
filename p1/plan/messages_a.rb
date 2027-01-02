# The messages of P1a, rendered by next_version's own formatter.
#   ruby messages_a.rb <checkout>
Encoding.default_external = Encoding::UTF_8
$LOAD_PATH.unshift( File.join( ARGV[0], 'lib' ) )
require 'ceedling/reportinator'
G = Reportinator
{
'directive-quote (raised)' => G.generate_guidance(
  lead:    %q{'test/test_port.c' can't be built. TEST_SOURCE_FILE("src/my\"port.c") holds \", and Ceedling can't read a quote in a build directive's path.},
  options: 'Rename the file or directory so its path holds no ".' ),
'dropped-test (COMPLAIN)' => G.generate_guidance(
  lead:    %q{This build leaves out a test. 'test/uart/test_uart_port.c' is the same file as 'test/spi/test_spi_port.c', which Ceedling runs in its place.},
  causes:  %q{Both are symbolic links to 'test/common/port_checks.c', and Ceedling counts links to one file as one file.},
  options: ['To run both, replace one link with a copy of the file.', %q{To run only one, leave the other out under :files ↳ :test, as in '-:test/uart/test_uart_port.c'.}] ),
'dropped-source (COMPLAIN)' => G.generate_guidance(
  lead:    %q{This release may lack code. 'src/b/uart.c' is the same file as 'src/a/uart.c', which Ceedling compiles in its place.},
  causes:  %q{Both are symbolic links to 'common/uart.c', and Ceedling counts links to one file as one file. The name "cfg.h" in 'src/b/uart.c' finds 'src/b/cfg.h'. In 'src/a/uart.c' it finds 'src/a/cfg.h'.},
  options: 'To compile both, replace one link with a copy of the file.' ),
'tilde-project (raised)' => G.generate_guidance(
  lead:    %q{Ceedling can't find the project file '~bob/p.yml', which --project names.},
  causes:  %q{Ceedling reads '~bob' as a directory of that name in the working directory.},
  options: ["Check the path's spelling.", %q{If you mean bob's home directory, write its full path. Or let the shell fill it in, with a space in place of any = and no quotes, as in --project ~bob/p.yml.}] ),
'tilde-project, from the environment (raised)' => G.generate_guidance(
  lead:    %q{Ceedling can't find the project file '~bob/p.yml', which the environment variable CEEDLING_PROJECT_FILE names.},
  causes:  %q{Ceedling reads '~bob' as a directory of that name in the working directory.},
  options: ["Check the path's spelling.", %q{If you mean bob's home directory, write its full path.}] ),
'directive-include-path (raised)' => G.generate_guidance(
  lead:    %q{The build stopped. 'vendor/inc', which TEST_INCLUDE_PATH() names in 'test/test_uart.c', doesn't exist.},
  options: ["Check the path's spelling. Ceedling reads it from the project root.", 'Create the directory.'] ),
'directive-include-path, through a link (raised)' => G.generate_guidance(
  lead:    %q{The build stopped. 'vendor/sdk/../port/inc', which TEST_INCLUDE_PATH() names in 'test/test_uart.c', doesn't exist.},
  causes:  %q{'vendor/sdk/' is a symbolic link to 'shared/sdk-2.1/'. A `..` after a link leaves the link's target, as it does for the compiler, so this path is 'shared/port/inc/'.},
  options: %q{Write the path without the link, as in TEST_INCLUDE_PATH("vendor/port/inc").} ),
'climb-two-readings (COMPLAIN)' => G.generate_guidance(
  lead:    %q{The build may use other files than you mean. :paths ↳ :include entry 'vendor/sdk/../port/inc' names 'shared/port/inc/'.},
  causes:  %q{'vendor/sdk/' is a symbolic link to 'shared/sdk-2.1/'. A `..` after a link leaves the link's target, as it does for the compiler. 'vendor/port/inc/' exists too.},
  options: ["If you mean 'shared/port/inc/', write that.", "If you mean 'vendor/port/inc/', write that."] ),
'two project files (raised)' => G.generate_guidance(
  lead:    %q{Ceedling can't choose a project file. Both 'project.yml' and 'ceedling.yml' exist in the project root.},
  options: ['Remove or rename one of them.', 'Name the one to use with --project.'] ),
}.each { |name, text| puts "--- #{name}", text, '' }
