#include <ruby.h>
#include <ruby/thread.h>
#include "kanti.h"

#include <stdint.h>
#include <stdlib.h>

static VALUE mKantiTts;
static VALUE eKantiError;
static VALUE eEmptyTextError;

#if defined(__GNUC__) || defined(__clang__)
__attribute__((noreturn))
#endif
static void raise_kanti_error(int err) {
    if (err == KANTI_ERR_EMPTY_TEXT) {
        rb_raise(eEmptyTextError, "%s", kanti_strerror(err));
    }
    rb_raise(eKantiError, "%s (code %d)", kanti_strerror(err), err);
}

static uint32_t extract_seed(VALUE vseed) {
    if (NIL_P(vseed)) return 0;
    return (uint32_t)NUM2ULONG(vseed);
}

typedef struct {
    const char *text;
    uint32_t seed;
    int16_t *pcm;
    size_t len;
    int err;
} say_job;

static void *say_nogvl(void *arg) {
    say_job *j = (say_job *)arg;
    j->err = kanti_say(j->text, j->seed, &j->pcm, &j->len);
    return NULL;
}

/* KantiTts._say_pcm(text, seed) -> binary String (little-endian int16 PCM) */
static VALUE rb_kanti_say_pcm(VALUE self, VALUE vtext, VALUE vseed) {
    (void)self;
    Check_Type(vtext, T_STRING);
    say_job job;
    job.text = StringValueCStr(vtext);
    job.seed = extract_seed(vseed);
    job.pcm = NULL;
    job.len = 0;
    job.err = KANTI_OK;

    rb_thread_call_without_gvl(say_nogvl, &job, RUBY_UBF_IO, NULL);
    if (job.err != KANTI_OK) {
        kanti_free(job.pcm);
        raise_kanti_error(job.err);
    }
    VALUE out = rb_str_new((const char *)job.pcm, (long)(job.len * sizeof(int16_t)));
    kanti_free(job.pcm);
    return out;
}

typedef struct {
    const char *text;
    uint32_t seed;
    uint8_t *wav;
    size_t len;
    int err;
} wav_job;

static void *wav_nogvl(void *arg) {
    wav_job *j = (wav_job *)arg;
    j->err = kanti_wav(j->text, j->seed, &j->wav, &j->len);
    return NULL;
}

/* KantiTts._wav(text, seed) -> binary String (WAV) */
static VALUE rb_kanti_wav(VALUE self, VALUE vtext, VALUE vseed) {
    (void)self;
    Check_Type(vtext, T_STRING);
    wav_job job;
    job.text = StringValueCStr(vtext);
    job.seed = extract_seed(vseed);
    job.wav = NULL;
    job.len = 0;
    job.err = KANTI_OK;

    rb_thread_call_without_gvl(wav_nogvl, &job, RUBY_UBF_IO, NULL);
    if (job.err != KANTI_OK) {
        kanti_free(job.wav);
        raise_kanti_error(job.err);
    }
    VALUE out = rb_str_new((const char *)job.wav, (long)job.len);
    kanti_free(job.wav);
    return out;
}

typedef struct {
    VALUE block;
    int state;
} rb_stream_ctx;

static VALUE yield_chunk_body(VALUE arg) {
    return rb_yield(arg);
}

static int rb_stream_trampoline(const int16_t *pcm, size_t count, void *user) {
    rb_stream_ctx *ctx = (rb_stream_ctx *)user;
    VALUE chunk = rb_str_new((const char *)pcm, (long)(count * sizeof(int16_t)));
    int state = 0;
    VALUE ret = rb_protect(yield_chunk_body, chunk, &state);
    if (state != 0) {
        ctx->state = state;
        return 1;
    }
    if (ret == Qfalse) {
        return 1;
    }
    return 0;
}

/* KantiTts._stream(text, seed) { |pcm_chunk_bytes| ... } -> total samples */
static VALUE rb_kanti_stream(VALUE self, VALUE vtext, VALUE vseed) {
    (void)self;
    Check_Type(vtext, T_STRING);
    rb_need_block();

    const char *text = StringValueCStr(vtext);
    uint32_t seed = extract_seed(vseed);

    rb_stream_ctx ctx;
    ctx.block = rb_block_proc();
    ctx.state = 0;

    int r = kanti_stream(text, seed, rb_stream_trampoline, &ctx);
    if (ctx.state != 0) {
        rb_jump_tag(ctx.state);
    }
    if (r < 0) {
        raise_kanti_error(r);
    }
    return INT2NUM(r);
}

static VALUE rb_kanti_version(VALUE self) {
    (void)self;
    return rb_str_new_cstr(kanti_version());
}

void Init_kanti_tts_native(void) {
    mKantiTts = rb_define_module("KantiTts");
    eKantiError = rb_define_class_under(mKantiTts, "Error", rb_eStandardError);
    eEmptyTextError = rb_define_class_under(mKantiTts, "EmptyTextError", eKantiError);

    rb_define_const(mKantiTts, "SAMPLE_RATE", INT2NUM(KANTI_SAMPLE_RATE));
    rb_define_const(mKantiTts, "DEFAULT_SEED", ULONG2NUM(KANTI_DEFAULT_SEED));

    rb_define_singleton_method(mKantiTts, "native_version", rb_kanti_version, 0);
    rb_define_singleton_method(mKantiTts, "_say_pcm", rb_kanti_say_pcm, 2);
    rb_define_singleton_method(mKantiTts, "_wav", rb_kanti_wav, 2);
    rb_define_singleton_method(mKantiTts, "_stream", rb_kanti_stream, 2);
}
