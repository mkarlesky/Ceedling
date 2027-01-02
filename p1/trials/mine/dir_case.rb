# A source named with its directory in another letter case
require_relative '../review/harness'
H = Harness
H.add 'directory of another letter case', files: H.mod( 'a' ).merge( 'src/Drv/x.c' => "int x(void){return 1;}\n", 'src/main.c' => "int main(void){return 0;}\n",
  'test/test_x.c' => "#include \"unity.h\"\nTEST_SOURCE_FILE(\"drv/x.c\")\nint x(void);\nvoid setUp(void) {}\nvoid tearDown(void) {}\nvoid test_x(void) { TEST_ASSERT_EQUAL_INT(1, x()); }\n" ), tasks: [%w[test:all]]
