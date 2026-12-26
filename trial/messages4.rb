$LOAD_PATH.unshift( File.join( ARGV[0], 'lib' ) )
require 'ceedling/reportinator'
show = ->( name, **parts ) { puts "### #{name}", Reportinator.generate_guidance( **parts ), '' }
show.( 'A2b name only', lead: %q('test/test_comm.c' may test the wrong code. Ceedling compiles 'src/hal/uart.c' for TEST_SOURCE_FILE("drivers/uart.c"), and only its filename matches.),
  causes: "No source file has a path that ends with 'drivers/uart.c'.",
  notes: 'A future release will stop the build here.',
  options: %q(If 'src/hal/uart.c' is the right file, write TEST_SOURCE_FILE("hal/uart.c"), which starts at 'src/'.) )
show.( 'A3 support', lead: %q('test/test_comm.c' builds without the source file it names. For TEST_SOURCE_FILE("src/clock.c"), Ceedling compiles the support file 'test/support/clock.c' in place of 'src/clock.c'.),
  causes: 'Ceedling matched the filename alone. It links every support file into every test, so a second file with the same functions would not link.',
  notes: "A future release will compile 'src/clock.c'.",
  options: ["To use the support file, delete the directive.", "To use 'src/clock.c', add '-:test/support/clock.c' to :files ↳ :support. That removes the support file from every test."] )
show.( 'A4 order', lead: %q('test/test_x.c' may test the wrong code. TEST_SOURCE_FILE("a/dup.c") names both 'src/a/dup.c' and 'lib/a/dup.c', and Ceedling compiles 'src/a/dup.c'.),
  causes: "Both 'src/' and 'lib/' are in :paths ↳ :source, and 'src/' comes first.",
  options: "To use 'lib/a/dup.c', list 'lib/' ahead of 'src/' in :paths ↳ :source." )
show.( 'A4 step 1', lead: %q('test/test_x.c' may test the wrong code. TEST_SOURCE_FILE("src/crc.c") names both 'vendor/acme/src/crc.c' and 'src/crc.c', and Ceedling compiles 'vendor/acme/src/crc.c'.),
  causes: "Both paths end with 'src/crc.c'. Ceedling keeps the file that earlier releases compile.",
  options: "To use 'src/crc.c', list its directory first in :paths ↳ :source." )
show.( 'A5', lead: %q('src/sensor.c' may build with the wrong header. Its #include "config.h" matches more than one header the preprocessor read, and Ceedling chose 'src/config.h', the first one read.),
  notes: ["'src/config.h'", "'src/sub/config.h'"], headings: { notes: 'HEADERS READ' },
  options: %q(If that's the wrong header, write more of its path in the #include, as in #include "sub/config.h".) )
show.( 'B1', lead: %q('test/test_sensor.c' may test a Partial of the wrong module. TEST_PARTIAL_MODULE_AT(drivers, sensor) uses 'lib/drivers/sensor.h', but the compiler would read 'src/drivers/sensor.h' for #include "drivers/sensor.h".),
  causes: "Ceedling matched the end of the header's path, as earlier releases do, and 'lib/' comes first.",
  notes: 'A future release will use the header the compiler reads.',
  options: %q(To use 'src/drivers/sensor.h' now, write 'src/drivers' for 'drivers' in each Partial directive for this module, and add '.' to :paths ↳ :include.) )
show.( 'B2', lead: %q('test/test_sensor.c' can't be built. TEST_PARTIAL_MODULE_AT(drivers, sensor) names no header or source file.),
  causes: %q(Ceedling looked for 'drivers/sensor.h' in each of this test's search paths, then for a header or source file whose path ends with 'drivers/sensor'.),
  options: ['Check the spelling of the module and its directory.', "Add the directory that holds 'drivers/' to :paths ↳ :include."] )
show.( 'C2', lead: %q('test/test_helper.c' may call real inline functions in place of their mocks. 'src/app.c' does not compile with the header copies that keep them out of this test, so Ceedling built it without the copies.),
  causes: %q(The compiler rejects the copies and accepts the originals. Its output appears to report one header read twice, as a copy and as the original. Its first error was: src/drivers/helper.h:3:8: error: redefinition of 'struct helper'),
  options: %q(Give that header an include guard. '#pragma once' does not match a copy with its original.) )
