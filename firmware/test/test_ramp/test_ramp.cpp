#include <unity.h>

#include "ramp.h"

void setUp() {}
void tearDown() {}

void test_steps_up_by_max_step() { TEST_ASSERT_EQUAL_INT16(5, ramp(0, 255, 5)); }
void test_steps_down_by_max_step() { TEST_ASSERT_EQUAL_INT16(-5, ramp(0, -255, 5)); }
void test_reaches_target_without_overshoot() {
    TEST_ASSERT_EQUAL_INT16(100, ramp(98, 100, 5));
    TEST_ASSERT_EQUAL_INT16(-100, ramp(-98, -100, 5));
}
void test_holds_at_target() { TEST_ASSERT_EQUAL_INT16(42, ramp(42, 42, 5)); }
void test_reverses_through_zero() {
    int16_t v = 255;
    int steps = 0;
    while (v != -255) { v = ramp(v, -255, 10); steps++; }
    TEST_ASSERT_EQUAL_INT(51, steps);
}
void test_full_range_with_large_step() { TEST_ASSERT_EQUAL_INT16(-255, ramp(255, -255, 510)); }
void test_non_positive_step_disables_limit() {
    TEST_ASSERT_EQUAL_INT16(255, ramp(0, 255, 0));
    TEST_ASSERT_EQUAL_INT16(-255, ramp(0, -255, -1));
}

int main() {
    UNITY_BEGIN();
    RUN_TEST(test_steps_up_by_max_step);
    RUN_TEST(test_steps_down_by_max_step);
    RUN_TEST(test_reaches_target_without_overshoot);
    RUN_TEST(test_holds_at_target);
    RUN_TEST(test_reverses_through_zero);
    RUN_TEST(test_full_range_with_large_step);
    RUN_TEST(test_non_positive_step_disables_limit);
    return UNITY_END();
}
