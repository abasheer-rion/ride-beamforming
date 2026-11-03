/* AD8318 power detector: ADC counts to volts to dBm to milliwatts. */
#ifndef BF_DETECTOR_H
#define BF_DETECTOR_H

float bf_counts_to_volts(float counts);
float bf_volts_to_dbm(float volts);
float bf_dbm_to_mw(float dbm);

#endif
