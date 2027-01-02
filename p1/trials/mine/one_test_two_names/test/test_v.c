#include "unity.h"
#include "uart_a.h"
#include "uart_b.h"
void setUp(void){} void tearDown(void){}
void test_v(void){ TEST_ASSERT_EQUAL(1, uart_a_init()); TEST_ASSERT_EQUAL(2, uart_b_init()); }
