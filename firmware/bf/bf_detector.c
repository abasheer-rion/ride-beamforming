#include <math.h>
#include "bf_config.h"
#include "bf_detector.h"

float bf_counts_to_volts(float counts)
{
    return counts * (BF_ADC_VREF / BF_ADC_FULL_SCALE);
}

/* Vout = slope * (Pin - intercept), so Pin = Vout / slope + intercept */
float bf_volts_to_dbm(float volts)
{
    return volts / BF_DET_SLOPE_V_PER_DB + BF_DET_INTERCEPT_DBM;
}

float bf_dbm_to_mw(float dbm)
{
    return powf(10.0f, dbm / 10.0f);
}
