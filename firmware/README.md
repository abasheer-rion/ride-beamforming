# Firmware

STM32 code for the receive board: the Nucleo F446RE sets the 16 phase shifter
switch lines and reads the AD8318 detector. This first part does step 1 of the
find then steer loop (listen). It steps through all 64 settings, reads the
detector at each one and sends the numbers to the PC over USB. MATLAB does the
rebuild, MUSIC and steer steps for now. We move those onto the board once the
listen numbers look right on the bench.

## Folders

| Folder | What is in it |
|---|---|
| `bf/` | Plain C with no ST code in it: switch mapping, detector conversion, the listen sweep, serial commands. |
| `stm32/` | The Nucleo side: GPIO, ADC, UART and timing through the HAL that CubeIDE generates. |
| `test/` | Runs everything in `bf/` on a laptop against a fake board. `make -C firmware/test` |

## Setting up the CubeIDE project

1. New STM32 project, board NUCLEO-F446RE, default peripherals on.
2. ADC1: channel IN0 (pin PA0), 12 bit, single conversion. PA0 is A0 on the Arduino header.
3. USART2: 115200 baud, 8N1. It is already wired to the ST-Link USB serial port.
4. Set these 16 pins as GPIO outputs, push pull: PC0 to PC11 and PB12 to PB15.
5. Generate code. Add `firmware/bf` and `firmware/stm32` as linked source folders and as include paths.
6. In `main.c`, inside the USER CODE blocks:
   - `/* USER CODE BEGIN Includes */` add `#include "bf_app.h"`
   - `/* USER CODE BEGIN 2 */` add `bf_app_init();`
   - `/* USER CODE BEGIN WHILE */` inside the loop add `bf_app_poll();`
7. Project properties, MCU settings: tick "Use float with printf". Without it the
   sweep prints blanks where the numbers should be.

## Wiring

| Signal | Nucleo pin |
|---|---|
| AD8318 VOUT | PA0 (A0) |
| Element 1, 90 deg stage, lines a / b | PC0 / PC1 |
| Element 1, 180 deg stage, lines a / b | PC2 / PC3 |
| Element 2, 90 / 180 deg stages | PC4, PC5 / PC6, PC7 |
| Element 3, 90 / 180 deg stages | PC8, PC9 / PC10, PC11 |
| Element 4, 90 / 180 deg stages | PB12, PB13 / PB14, PB15 |
| Ground | any GND, shared with the RF board |

Line a goes high when that stage takes its delay line, and line b is always the
opposite. We still need to check this against the SKY13587 truth table and swap
a and b in the pin table if the switch wants it the other way round.

## Talking to it

Any serial terminal at 115200, or `matlab/firmware_read_sweep.m`.

| Command | Does |
|---|---|
| `SWEEP` | Listens at all 64 settings and prints one CSV row per setting, plus the total time. |
| `SET a b c d` | Holds the four elements at those states (0 to 3). |
| `READ` | One detector reading at the held setting. |
| `HELP` | Lists the commands. |

Setting numbers match `matlab/ura_find_then_steer.m`: element 1 stays at state 0
and element 2 changes fastest, so setting q here is column q+1 of `S` there.

## Timing

Each setting waits 20 us for the switches, then averages 16 ADC samples. On the
fake board that is 36 us per setting against the 0.68 ms the report allows, so a
full sweep is about 2.3 ms. We will measure the real settle time and lower it.

## Still to do

- Confirm the SKY13587 control truth table and the pin assignment against our board.
- Measure the AD8318 slope and intercept at 5.8 GHz and replace the data sheet values in `bf/bf_config.h`.
- Broadside calibration, then the rebuild, MUSIC and steer steps on the board.
