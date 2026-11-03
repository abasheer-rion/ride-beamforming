/* What the beamforming code needs from the board. bf_hw_stm32.c provides it
   on the Nucleo; the tests provide a fake one so everything runs on a laptop. */
#ifndef BF_HW_H
#define BF_HW_H

#include <stdint.h>

void     bf_hw_set_lines(uint16_t lines);   /* all 16 control lines at once */
void     bf_hw_delay_us(uint32_t us);
uint16_t bf_hw_adc_read(void);              /* one detector sample, 0 to 4095 */
uint32_t bf_hw_micros(void);
void     bf_hw_write(const char *s);        /* text out to the PC */

#endif
