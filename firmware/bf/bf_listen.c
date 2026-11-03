#include "bf_hw.h"
#include "bf_listen.h"
#include "bf_switches.h"

void bf_apply_states(const uint8_t states[BF_ELEMENTS])
{
    bf_hw_set_lines(bf_lines_for_states(states));
}

float bf_read_detector(void)
{
    uint32_t sum = 0;
    bf_hw_delay_us(BF_SETTLE_US);
    for (uint32_t i = 0; i < BF_SAMPLES; i++)
        sum += bf_hw_adc_read();
    return (float)sum / (float)BF_SAMPLES;
}

void bf_listen(bf_sweep_t *out)
{
    uint8_t states[BF_ELEMENTS];
    uint32_t t0 = bf_hw_micros();
    for (uint8_t q = 0; q < BF_SETTINGS; q++) {
        bf_setting_states(q, states);
        bf_apply_states(states);
        out->counts[q] = bf_read_detector();
    }
    out->elapsed_us = bf_hw_micros() - t0;
}
