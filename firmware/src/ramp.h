#pragma once

#include <stdint.h>

// Moves current toward target by at most max_step per call, so motor PWM
// changes gradually and start/stop current spikes stay small.
// max_step <= 0 means no limit (jump straight to target).
static inline int16_t ramp(int16_t current, int16_t target, int16_t max_step) {
    if (max_step <= 0) return target;
    int32_t delta = (int32_t)target - current;
    if (delta > max_step) return current + max_step;
    if (delta < -max_step) return current - max_step;
    return target;
}
