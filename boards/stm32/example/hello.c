#include "main.h"
#include "kanti.h"
extern UART_HandleTypeDef huart3;
static int uart_audio(const int16_t *p, size_t n, void *user) {
    UART_HandleTypeDef *port = user;
    return HAL_UART_Transmit(port, (uint8_t *)p, (uint16_t)(n * 2), 1000) != HAL_OK;
}
kanti_result hello(void) {
    return kanti_stream("Hello, I am Kanti.", KANTI_SEED, uart_audio, &huart3);
}
