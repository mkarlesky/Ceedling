# The messages of P1b, rendered by next_version's own formatter.
#   ruby messages_b.rb <checkout>
Encoding.default_external = Encoding::UTF_8
$LOAD_PATH.unshift( File.join( ARGV[0], 'lib' ) )
require 'ceedling/reportinator'
G = Reportinator
{
'missing-one (raised)' => G.generate_guidance(
  lead:    %q{The build can't start. :paths ↳ :test entry 'tset/**' matches no directory.},
  notes:   %q{Ceedling looked after the :pre_build and :pre_test_build hooks, so a directory that one of them makes counts.},
  options: ["Check the entry's spelling.", 'Create the directory.', 'Remove the entry.'] ),
'missing-many (raised)' => G.generate_guidance(
  lead:    %q{The build can't start. 3 entries of the project file name nothing.},
  notes:   [%q{:paths ↳ :test entry 'tset/**' matches no directory}, %q{:paths ↳ :include entry 'vendor/sdk/inc' names no directory}, %q{:files ↳ :source entry '+:src/extra.c' names no file}],
  options: ["Check each entry's spelling.", 'Create what an entry names.', 'Remove the entry.'],
  closing: %q{Ceedling looked after the :pre_build and :pre_test_build hooks, so what one of them makes counts.},
  headings: { notes: 'ENTRIES' } ),
'missing-listing (COMPLAIN)' => G.generate_guidance(
  lead:    %q{This list may be incomplete. :paths ↳ :include entry 'vendor/sdk/inc' names no directory.},
  notes:   %q{A listing task runs no dependency fetch and no build hook, so a directory that one of them makes may not exist yet.},
  options: ["Check the entry's spelling.", 'Run a build, then list again.'] ),
'late-edit (raised)' => G.generate_guidance(
  lead:    %q{The build stopped. 'plugins/mine/lib/mine.rb' changes COLLECTION_ALL_TESTS at line 12, after Ceedling collected this build's files.},
  causes:  %q{Ceedling collects the files right after the :pre_test_build or :pre_release_build hook. A later change can't reach the build, so the lists are frozen.},
  options: %q{Make the change in the plugin's setup(), or in its pre_build(), pre_test_build() or pre_release_build().} ),
'missing-check (raised)' => G.generate_guidance(
  lead:    %q{The project configuration has an entry that names nothing. :paths ↳ :include entry 'vendor/sdk/inc' names no directory.},
  notes:   %q{This command runs no dependency fetch and no build hook, so a directory that one of them makes may not exist yet.},
  options: ["Check the entry's spelling.", 'Create the directory.', 'If a build makes the directory, run the build first.'] ),
'operator-entry (COMPLAIN)' => G.generate_guidance(
  lead:    %q{The build may use a wrong path. :paths ↳ :include entry 'inc/a$HOME' holds $, which the shell expands even inside double quotes.},
  causes:  %q{Ceedling passes each path to the shell inside double quotes, and doesn't support a path that holds a shell operator.},
  options: %q{Rename the directory so its path holds no $.} ),
'operator-setting (COMPLAIN)' => G.generate_guidance(
  lead:    %q{The build may use a wrong path. :project ↳ :build_root ⇒ 'b%OS%' holds %, which cmd.exe expands even inside double quotes.},
  causes:  %q{Ceedling passes each path to the shell inside double quotes, and doesn't support a path that holds a shell operator.},
  options: %q{Choose a build root whose path holds no %.} ),
'operator-quote (COMPLAIN)' => G.generate_guidance(
  lead:    %q{The build may use a wrong path. :paths ↳ :source entry 'src/my"lib' holds ", which ends the double quotes Ceedling puts around each path.},
  causes:  %q{Ceedling passes each path to the shell inside double quotes, and doesn't support a path that holds a shell operator.},
  options: %q{Rename the directory so its path holds no ".} ),
}.each { |name, text| puts "--- #{name}", text, '' }
puts '--- root-backslash (raised)', G.generate_guidance(
  lead:    %q{Ceedling can't load this project. The project root '/home/me/work/a\b' holds \, which Ceedling reads as a directory separator.},
  options: %q{Rename the directory so its path holds no \.} )
