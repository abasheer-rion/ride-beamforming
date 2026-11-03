#include <stdio.h>
#include <string.h>
#include "bf_cmd.h"
#include "bf_detector.h"
#include "bf_hw.h"
#include "bf_listen.h"
#include "bf_switches.h"

static char buf[64];
static size_t len;

static void print_reading(int setting, const uint8_t st[BF_ELEMENTS], float counts)
{
    char line[96];
    float v = bf_counts_to_volts(counts);
    snprintf(line, sizeof line, "%d,%u,%u,%u,%u,%.1f,%.4f,%.2f\r\n", setting,
             st[0], st[1], st[2], st[3], (double)counts, (double)v, (double)bf_volts_to_dbm(v));
    bf_hw_write(line);
}

static void cmd_sweep(void)
{
    static bf_sweep_t sw;
    uint8_t st[BF_ELEMENTS];
    char line[64];
    bf_listen(&sw);
    bf_hw_write("# sweep start\r\nsetting,s1,s2,s3,s4,counts,volts,dbm\r\n");
    for (int q = 0; q < BF_SETTINGS; q++) {
        bf_setting_states((uint8_t)q, st);
        print_reading(q, st, sw.counts[q]);
    }
    snprintf(line, sizeof line, "# sweep end, %d settings, %lu us\r\n", BF_SETTINGS, (unsigned long)sw.elapsed_us);
    bf_hw_write(line);
}

static uint8_t held[BF_ELEMENTS];

static void cmd_set(const char *args)
{
    unsigned a, b, c, d;
    if (sscanf(args, "%u %u %u %u", &a, &b, &c, &d) != 4 || a > 3 || b > 3 || c > 3 || d > 3) {
        bf_hw_write("ERR SET needs four states, 0 to 3\r\n");
        return;
    }
    held[0] = (uint8_t)a; held[1] = (uint8_t)b; held[2] = (uint8_t)c; held[3] = (uint8_t)d;
    bf_apply_states(held);
    bf_hw_write("OK\r\n");
}

void bf_cmd_line(const char *line)
{
    while (*line == ' ') line++;
    if (strncmp(line, "SWEEP", 5) == 0)      cmd_sweep();
    else if (strncmp(line, "SET", 3) == 0)   cmd_set(line + 3);
    else if (strncmp(line, "READ", 4) == 0)  { bf_hw_write("setting,s1,s2,s3,s4,counts,volts,dbm\r\n");
                                               print_reading(-1, held, bf_read_detector()); }
    else if (strncmp(line, "HELP", 4) == 0)  bf_hw_write("SWEEP | SET a b c d | READ | HELP\r\n");
    else if (*line)                           bf_hw_write("ERR unknown command, try HELP\r\n");
}

void bf_cmd_char(char c)
{
    if (c == '\r' || c == '\n') {
        buf[len] = '\0';
        if (len) bf_cmd_line(buf);
        len = 0;
    } else if (len < sizeof buf - 1) {
        buf[len++] = (c >= 'a' && c <= 'z') ? (char)(c - 32) : c;
    }
}
