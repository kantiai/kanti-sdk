#include "kanti.h"
#include "pico/stdlib.h"
#include "hardware/clocks.h"
#include "hardware/pio.h"
#include "audio.pio.h"

static int16_t pcm[48000];

int main(void) {
    kanti_result result = kanti_say("Hello, I am Kanti.", KANTI_SEED, pcm, 48000);
    if (result.status != KANTI_OK) return 1;
    PIO p = pio0;
    uint sm = pio_claim_unused_sm(p, true);
    uint offset = pio_add_program(p, &audio_program);
    pio_sm_config c = audio_program_get_default_config(offset);
    for (uint pin = 9; pin <= 11; ++pin) pio_gpio_init(p, pin);
    pio_sm_set_consecutive_pindirs(p, sm, 9, 3, true);
    sm_config_set_out_pins(&c, 9, 1);
    sm_config_set_sideset_pins(&c, 10);
    sm_config_set_out_shift(&c, false, true, 32);
    sm_config_set_fifo_join(&c, PIO_FIFO_JOIN_TX);
    sm_config_set_clkdiv(&c, (float)clock_get_hz(clk_sys) / (48000 * 64));
    pio_sm_init(p, sm, offset, &c);
    pio_sm_exec(p, sm, pio_encode_set(pio_x, 14));
    pio_sm_set_enabled(p, sm, true);
    for (size_t i = 0; i < result.count; ++i) {
        uint32_t frame = (uint16_t)pcm[i] * 0x10001u;
        pio_sm_put_blocking(p, sm, frame);
        pio_sm_put_blocking(p, sm, frame);
    }
    for (int i=0; i<32; ++i) pio_sm_put_blocking(p, sm, 0);
    while (true) tight_loop_contents();
}
