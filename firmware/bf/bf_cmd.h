/* Text commands from the PC, one per line, 115200 baud.

     SWEEP            listen at all 64 settings, print one CSV row per setting
     SET a b c d      set element states (0 to 3 each), then hold
     READ             one detector reading at the current setting
     HELP             list the commands

   Sweep output, which matlab/firmware_read_sweep.m reads:
     # sweep start
     setting,s1,s2,s3,s4,counts,volts,dbm
     0,0,0,0,0,1234.5,0.9946,-19.79
     ...
     # sweep end, 64 settings, 2391 us
*/
#ifndef BF_CMD_H
#define BF_CMD_H

#include <stddef.h>

/* Feed one received character. A full line runs its command. */
void bf_cmd_char(char c);

/* Run one complete line (no newline). Used by bf_cmd_char and the tests. */
void bf_cmd_line(const char *line);

#endif
