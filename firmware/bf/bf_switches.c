#include "bf_switches.h"

void bf_setting_states(uint8_t setting, uint8_t states[BF_ELEMENTS])
{
    setting %= BF_SETTINGS;
    states[0] = 0;
    states[1] = setting % 4u;
    states[2] = (setting / 4u) % 4u;
    states[3] = setting / 16u;
}

uint16_t bf_lines_for_states(const uint8_t states[BF_ELEMENTS])
{
    uint16_t lines = 0;
    for (unsigned e = 0; e < BF_ELEMENTS; e++) {
        unsigned s = states[e] % BF_STATES;
        unsigned base = 4u * e;
        /* state 1 = 90, state 2 = 180, state 3 = both delay lines */
        lines |= (s & 1u) ? (1u << (base + 0)) : (1u << (base + 1));
        lines |= (s & 2u) ? (1u << (base + 2)) : (1u << (base + 3));
    }
    return lines;
}
