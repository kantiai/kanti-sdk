#define PERL_NO_GET_CONTEXT
#include "EXTERN.h"
#include "perl.h"
#include "XSUB.h"

#include "kanti.h"
#include <stdint.h>
#include <stdlib.h>

typedef struct {
    pTHX;
    SV *cb;
    int aborted;
} perl_stream_ctx;

static int perl_stream_trampoline(const int16_t *pcm, size_t count, void *user) {
    perl_stream_ctx *ctx = (perl_stream_ctx *)user;
    dTHXa(ctx->my_perl);
    dSP;
    ENTER;
    SAVETMPS;

    PUSHMARK(SP);
    XPUSHs(sv_2mortal(newSVpvn((const char *)pcm, (STRLEN)(count * sizeof(int16_t)))));
    XPUSHs(sv_2mortal(newSVuv((UV)count)));
    PUTBACK;

    int nret = call_sv(ctx->cb, G_SCALAR);
    SPAGAIN;
    int stop = 0;
    if (nret >= 1) {
        SV *ret = POPs;
        if (SvOK(ret) && !SvTRUE(ret)) {
            stop = 1;
        }
    }
    PUTBACK;
    FREETMPS;
    LEAVE;
    return stop;
}

MODULE = Kanti::TTS		PACKAGE = Kanti::TTS

PROTOTYPES: DISABLE

const char *
version()
    CODE:
        RETVAL = kanti_version();
    OUTPUT:
        RETVAL

int
sample_rate()
    CODE:
        RETVAL = kanti_sample_rate();
    OUTPUT:
        RETVAL

unsigned int
default_seed()
    CODE:
        RETVAL = (unsigned int)kanti_default_seed();
    OUTPUT:
        RETVAL

SV *
_say_pcm(text, seed = 0)
    const char *text
    unsigned int seed
    CODE:
        int16_t *pcm = NULL;
        size_t len = 0;
        int err = kanti_say(text, (uint32_t)seed, &pcm, &len);
        if (err != KANTI_OK) {
            kanti_free(pcm);
            croak("kanti(%d): %s", err, kanti_strerror(err));
        }
        RETVAL = newSVpvn((const char *)pcm, (STRLEN)(len * sizeof(int16_t)));
        kanti_free(pcm);
    OUTPUT:
        RETVAL

SV *
_wav(text, seed = 0)
    const char *text
    unsigned int seed
    CODE:
        uint8_t *wav = NULL;
        size_t len = 0;
        int err = kanti_wav(text, (uint32_t)seed, &wav, &len);
        if (err != KANTI_OK) {
            kanti_free(wav);
            croak("kanti(%d): %s", err, kanti_strerror(err));
        }
        RETVAL = newSVpvn((const char *)wav, (STRLEN)len);
        kanti_free(wav);
    OUTPUT:
        RETVAL

void
_wav_to_file(text, path, seed = 0)
    const char *text
    const char *path
    unsigned int seed
    CODE:
        int err = kanti_wav_to_file(text, (uint32_t)seed, path);
        if (err != KANTI_OK) {
            croak("kanti(%d): %s", err, kanti_strerror(err));
        }

int
_stream(text, cb, seed = 0)
    const char *text
    SV *cb
    unsigned int seed
    CODE:
        if (!SvROK(cb) || SvTYPE(SvRV(cb)) != SVt_PVCV) {
            croak("kanti: callback must be a CODE reference");
        }
        perl_stream_ctx ctx;
        ctx.my_perl = aTHX;
        ctx.cb = cb;
        ctx.aborted = 0;
        int r = kanti_stream(text, (uint32_t)seed, perl_stream_trampoline, &ctx);
        if (r < 0) {
            croak("kanti(%d): %s", r, kanti_strerror(r));
        }
        RETVAL = r;
    OUTPUT:
        RETVAL
