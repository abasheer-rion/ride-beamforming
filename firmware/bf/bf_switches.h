/* Phase shifter switch control: setting number to states to control lines. */
#ifndef BF_SWITCHES_H
#define BF_SWITCHES_H

#include <stdint.h>
#include "bf_config.h"

/* Phase state of each element for one of the 64 listen settings.
   Element 1 stays at state 0. Element 2 changes fastest, then 3, then 4,
   the same order as ndgrid in matlab/ura_find_then_steer.m, so setting q here
   is column q+1 of S there. */
void bf_setting_states(uint8_t setting, uint8_t states[BF_ELEMENTS]);

/* Bit pattern for the 16 control lines. Bit i is line i in the pin table.
   For each element: line 4e+0 / 4e+1 drive the 90 deg stage,
   line 4e+2 / 4e+3 drive the 180 deg stage. Each pair is driven opposite:
   the first line is high when that stage takes the delay line. */
uint16_t bf_lines_for_states(const uint8_t states[BF_ELEMENTS]);

#endif
