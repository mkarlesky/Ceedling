#include "unity.h"
int uart_a_init(void); int uart_b_init(void);
TEST_SOURCE_FILE("src/a/uart_a.c")
TEST_SOURCE_FILE("src/b/uart_b.c")
void setUp(void){} void tearDown(void){}
void test_d(void){ TEST_ASSERT_EQUAL(3, uart_a_init()+uart_b_init()); }
