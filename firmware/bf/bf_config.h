/* Settings for the 2x2 receive board. Change pins and timing here only. */
#ifndef BF_CONFIG_H
#define BF_CONFIG_H

#define BF_ELEMENTS        4   /* 2x2 grid, element 1 is the phase reference */
#define BF_STATES          4   /* 2 bit phase shifter: 0, 90, 180, 270 deg */
#define BF_SETTINGS       64   /* element 1 held at 0 deg, the other three free: 4^3 */
#define BF_LINES          16   /* 4 elements x 2 stages x 2 control lines */

/* Time from changing the switches to the first detector sample. The SKY13587
   switches in well under a microsecond and the AD8318 follows in tens of
   nanoseconds, so this is margin. Measure it on the bench and lower it. */
#define BF_SETTLE_US      20u

/* Detector samples averaged per setting. */
#define BF_SAMPLES        16u

/* AD8318 transfer, from the data sheet at 5.8 GHz. The slope is negative:
   more input power gives a lower output voltage. Replace both with our own
   measured values once we sweep the detector with a signal generator. */
#define BF_DET_SLOPE_V_PER_DB   (-0.025f)
#define BF_DET_INTERCEPT_DBM    (20.0f)

/* ADC on the Nucleo: 12 bit, 3.3 V reference. */
#define BF_ADC_FULL_SCALE  4095.0f
#define BF_ADC_VREF        3.3f

#endif
