/* Nucleo F446RE side of bf_hw.h, using the HAL that STM32CubeIDE generates.
   CubeIDE setup is in firmware/README.md: ADC1 on PA0, USART2 at 115200,
   and the 16 pins below as push pull outputs. */
#include <string.h>
#include "main.h"
#include "bf_hw.h"
#include "bf_config.h"

extern ADC_HandleTypeDef hadc1;
extern UART_HandleTypeDef huart2;

/* Line i in bf_switches.h goes to pin i here. Morpho headers, chosen to keep
   clear of PA2/PA3 (USB serial), PA5 (LED), PA13/PA14 (debugger), PC13 (button). */
static GPIO_TypeDef *const port[BF_LINES] = {
    GPIOC, GPIOC, GPIOC, GPIOC,   /* element 1: 90 a, 90 b, 180 a, 180 b */
    GPIOC, GPIOC, GPIOC, GPIOC,   /* element 2 */
    GPIOC, GPIOC, GPIOC, GPIOC,   /* element 3 */
    GPIOB, GPIOB, GPIOB, GPIOB,   /* element 4 */
};
static const uint16_t pin[BF_LINES] = {
    GPIO_PIN_0,  GPIO_PIN_1,  GPIO_PIN_2,  GPIO_PIN_3,
    GPIO_PIN_4,  GPIO_PIN_5,  GPIO_PIN_6,  GPIO_PIN_7,
    GPIO_PIN_8,  GPIO_PIN_9,  GPIO_PIN_10, GPIO_PIN_11,
    GPIO_PIN_12, GPIO_PIN_13, GPIO_PIN_14, GPIO_PIN_15,
};

void bf_hw_init(void)
{
    /* cycle counter for microsecond timing */
    CoreDebug->DEMCR |= CoreDebug_DEMCR_TRCENA_Msk;
    DWT->CYCCNT = 0;
    DWT->CTRL |= DWT_CTRL_CYCCNTENA_Msk;
}

/* One BSRR write per port, so every line on a port changes at the same time. */
void bf_hw_set_lines(uint16_t lines)
{
    uint32_t bsrr_c = 0, bsrr_b = 0;
    for (int i = 0; i < BF_LINES; i++) {
        uint32_t bit = (lines >> i) & 1u ? pin[i] : ((uint32_t)pin[i] << 16);
        if (port[i] == GPIOC) bsrr_c |= bit; else bsrr_b |= bit;
    }
    GPIOC->BSRR = bsrr_c;
    GPIOB->BSRR = bsrr_b;
}

uint32_t bf_hw_micros(void)
{
    return DWT->CYCCNT / (SystemCoreClock / 1000000u);
}

void bf_hw_delay_us(uint32_t us)
{
    uint32_t start = DWT->CYCCNT, ticks = us * (SystemCoreClock / 1000000u);
    while (DWT->CYCCNT - start < ticks) { }
}

uint16_t bf_hw_adc_read(void)
{
    HAL_ADC_Start(&hadc1);
    HAL_ADC_PollForConversion(&hadc1, 1);
    return (uint16_t)HAL_ADC_GetValue(&hadc1);
}

void bf_hw_write(const char *s)
{
    HAL_UART_Transmit(&huart2, (uint8_t *)s, (uint16_t)strlen(s), 100);
}
