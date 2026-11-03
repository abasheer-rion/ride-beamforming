/* Fake board for the tests. The detector reading comes from a beacon straight
   ahead (broadside): every antenna gets the same signal, so the combiner output
   depends only on the phase states the switches pick. */
#include <complex.h>
#include <math.h>
#include <string.h>
#include "bf_hw.h"
#include "fake_hw.h"

uint16_t fake_lines;
int      fake_set_calls;
uint32_t fake_clock_us;
char     fake_out[16384];

static int state_of(int e)
{
    int b90  = (fake_lines >> (4 * e + 0)) & 1;
    int b180 = (fake_lines >> (4 * e + 2)) & 1;
    return b90 + 2 * b180;
}

void fake_reset(void)
{
    fake_lines = 0; fake_set_calls = 0; fake_clock_us = 0; fake_out[0] = '\0';
}

void bf_hw_set_lines(uint16_t lines) { fake_lines = lines; fake_set_calls++; }
void bf_hw_delay_us(uint32_t us)     { fake_clock_us += us; }
uint32_t bf_hw_micros(void)          { return fake_clock_us; }
void bf_hw_write(const char *s)      { strncat(fake_out, s, sizeof fake_out - strlen(fake_out) - 1); }

/* Combiner power for a broadside beacon, mapped onto the AD8318 range:
   all in phase (sum 4) reads about 0.6 V, a full cancel reads near 2.0 V. */
uint16_t bf_hw_adc_read(void)
{
    double complex y = 0;
    for (int e = 0; e < 4; e++)
        y += cexp(-I * M_PI / 2 * state_of(e));
    double p_db = 20 * log10(cabs(y) / 4 + 1e-3);    /* 0 dB when in phase */
    double volts = 0.6 - 0.025 * p_db;               /* lower power, higher volts */
    fake_clock_us += 1;
    return (uint16_t)(volts / 3.3 * 4095 + 0.5);
}
