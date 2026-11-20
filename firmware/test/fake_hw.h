#ifndef FAKE_HW_H
#define FAKE_HW_H
#include <stdint.h>
extern uint16_t fake_lines;
extern int      fake_set_calls;
extern uint32_t fake_clock_us;
extern char     fake_out[16384];
void fake_reset(void);
#endif
