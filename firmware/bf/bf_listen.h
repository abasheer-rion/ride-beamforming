/* Step 1 of the loop: listen at every setting and record the detector. */
#ifndef BF_LISTEN_H
#define BF_LISTEN_H

#include <stdint.h>
#include "bf_config.h"

typedef struct {
    float    counts[BF_SETTINGS];   /* mean ADC counts at each setting */
    uint32_t elapsed_us;            /* whole sweep, settle time included */
} bf_sweep_t;

/* Apply one set of element states to the switches. */
void bf_apply_states(const uint8_t states[BF_ELEMENTS]);

/* Mean of BF_SAMPLES detector readings, after the settle time. */
float bf_read_detector(void);

/* All 64 settings in order. */
void bf_listen(bf_sweep_t *out);

#endif
