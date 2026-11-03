/* Called from main.c. Paste the two calls shown in firmware/README.md into the
   USER CODE sections so CubeIDE keeps them when it regenerates main.c. */
#include "main.h"
#include "bf_app.h"
#include "bf_cmd.h"
#include "bf_hw.h"
#include "bf_listen.h"

extern UART_HandleTypeDef huart2;
void bf_hw_init(void);

void bf_app_init(void)
{
    uint8_t zero[BF_ELEMENTS] = {0, 0, 0, 0};
    bf_hw_init();
    bf_apply_states(zero);
    bf_hw_write("\r\nride-beamforming listen firmware, type HELP\r\n");
}

void bf_app_poll(void)
{
    uint8_t c;
    if (HAL_UART_Receive(&huart2, &c, 1, 0) == HAL_OK)
        bf_cmd_char((char)c);
}
