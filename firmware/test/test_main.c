#include <math.h>
#include <stdio.h>
#include <string.h>
#include "bf_cmd.h"
#include "bf_detector.h"
#include "bf_listen.h"
#include "bf_switches.h"
#include "fake_hw.h"

static int fails, checks;
#define CHECK(cond) do { checks++; if (!(cond)) { fails++; printf("FAIL %s:%d  %s\n", __FILE__, __LINE__, #cond); } } while (0)

static void test_setting_order(void)
{
    uint8_t s[4];
    /* matches ndgrid in ura_find_then_steer.m: element 2 fastest */
    bf_setting_states(0, s);  CHECK(s[0] == 0 && s[1] == 0 && s[2] == 0 && s[3] == 0);
    bf_setting_states(1, s);  CHECK(s[1] == 1 && s[2] == 0 && s[3] == 0);
    bf_setting_states(4, s);  CHECK(s[1] == 0 && s[2] == 1 && s[3] == 0);
    bf_setting_states(16, s); CHECK(s[1] == 0 && s[2] == 0 && s[3] == 1);
    bf_setting_states(63, s); CHECK(s[0] == 0 && s[1] == 3 && s[2] == 3 && s[3] == 3);
}

static void test_lines(void)
{
    uint16_t seen[64];
    for (uint8_t q = 0; q < 64; q++) {
        uint8_t s[4];
        bf_setting_states(q, s);
        uint16_t l = bf_lines_for_states(s);
        seen[q] = l;
        for (int pair = 0; pair < 8; pair++) {             /* each pair driven opposite */
            int a = (l >> (2 * pair)) & 1, b = (l >> (2 * pair + 1)) & 1;
            CHECK(a != b);
        }
    }
    for (int i = 0; i < 64; i++)                           /* every setting is distinct */
        for (int j = i + 1; j < 64; j++) CHECK(seen[i] != seen[j]);
    uint8_t all3[4] = {3, 3, 3, 3};
    CHECK(bf_lines_for_states(all3) == 0x5555);            /* every stage on its delay line */
    uint8_t all0[4] = {0, 0, 0, 0};
    CHECK(bf_lines_for_states(all0) == 0xAAAA);            /* every stage on its reference line */
}

static void test_detector(void)
{
    /* data sheet line: 20 dBm intercept, -25 mV/dB, so 1.0 V is -20 dBm */
    CHECK(fabsf(bf_volts_to_dbm(1.0f) - (-20.0f)) < 1e-4f);
    CHECK(fabsf(bf_volts_to_dbm(0.5f) - 0.0f) < 1e-4f);
    CHECK(fabsf(bf_counts_to_volts(4095.0f) - 3.3f) < 1e-4f);
    CHECK(fabsf(bf_dbm_to_mw(0.0f) - 1.0f) < 1e-6f);
    CHECK(fabsf(bf_dbm_to_mw(-30.0f) - 0.001f) < 1e-7f);
}

static void test_listen(void)
{
    bf_sweep_t sw;
    fake_reset();
    bf_listen(&sw);
    CHECK(fake_set_calls == 64);
    /* broadside beacon: setting 0 (all in phase) gives the lowest voltage, the most power */
    int best = 0;
    for (int q = 1; q < 64; q++) if (sw.counts[q] < sw.counts[best]) best = q;
    CHECK(best == 0);
    /* settle plus samples, well inside 0.68 ms per setting */
    CHECK(sw.elapsed_us == 64u * (BF_SETTLE_US + BF_SAMPLES));
    CHECK(sw.elapsed_us / 64u < 680u);
}

static int count_lines(const char *s)
{
    int n = 0;
    for (; *s; s++) if (*s == '\n') n++;
    return n;
}

static void test_commands(void)
{
    fake_reset();
    const char *in = "sweep\r\n";
    for (const char *p = in; *p; p++) bf_cmd_char(*p);
    CHECK(strstr(fake_out, "# sweep start") != NULL);
    CHECK(strstr(fake_out, "setting,s1,s2,s3,s4,counts,volts,dbm") != NULL);
    CHECK(strstr(fake_out, "\r\n63,0,3,3,3,") != NULL);
    CHECK(strstr(fake_out, "# sweep end, 64 settings") != NULL);
    CHECK(count_lines(fake_out) == 64 + 3);

    fake_reset();
    bf_cmd_line("SET 0 1 2 3");
    CHECK(strcmp(fake_out, "OK\r\n") == 0);
    uint8_t s[4] = {0, 1, 2, 3};
    CHECK(fake_lines == bf_lines_for_states(s));

    fake_reset();
    bf_cmd_line("SET 0 1 4 0");
    CHECK(strncmp(fake_out, "ERR", 3) == 0);
    fake_reset();
    bf_cmd_line("PING");
    CHECK(strncmp(fake_out, "ERR", 3) == 0);
}

int main(void)
{
    test_setting_order();
    test_lines();
    test_detector();
    test_listen();
    test_commands();
    printf("%d checks, %d failed\n", checks, fails);
    return fails != 0;
}
