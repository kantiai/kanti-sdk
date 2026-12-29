#include <erl_nif.h>
#include "kanti.h"

#include <stdint.h>
#include <stdlib.h>
#include <string.h>

static ERL_NIF_TERM err_atom(ErlNifEnv *env, int err) {
    switch (err) {
        case KANTI_ERR_INVALID_ARG: return enif_make_atom(env, "invalid_arg");
        case KANTI_ERR_EMPTY_TEXT:  return enif_make_atom(env, "empty_text");
        case KANTI_ERR_UNSPEAKABLE: return enif_make_atom(env, "unspeakable");
        case KANTI_ERR_OOM:         return enif_make_atom(env, "oom");
        case KANTI_ERR_ABORTED:     return enif_make_atom(env, "aborted");
        case KANTI_ERR_IO:          return enif_make_atom(env, "io");
        default:                    return enif_make_atom(env, "internal");
    }
}

static ERL_NIF_TERM make_error(ErlNifEnv *env, int err) {
    return enif_make_tuple2(env, enif_make_atom(env, "error"), err_atom(env, err));
}

static char *bin_to_cstr(const ErlNifBinary *bin) {
    char *s = (char *)malloc(bin->size + 1);
    if (!s) return NULL;
    memcpy(s, bin->data, bin->size);
    s[bin->size] = '\0';
    return s;
}

static ERL_NIF_TERM nif_version(ErlNifEnv *env, int argc, const ERL_NIF_TERM argv[]) {
    (void)argc; (void)argv;
    const char *v = kanti_version();
    size_t len = strlen(v);
    ErlNifBinary out;
    if (!enif_alloc_binary(len, &out)) return make_error(env, KANTI_ERR_OOM);
    memcpy(out.data, v, len);
    return enif_make_binary(env, &out);
}

static ERL_NIF_TERM nif_say_pcm(ErlNifEnv *env, int argc, const ERL_NIF_TERM argv[]) {
    ErlNifBinary text_bin;
    unsigned int seed = 0;
    if (argc != 2 || !enif_inspect_binary(env, argv[0], &text_bin) || !enif_get_uint(env, argv[1], &seed)) {
        return enif_make_badarg(env);
    }
    char *text = bin_to_cstr(&text_bin);
    if (!text) return make_error(env, KANTI_ERR_OOM);

    int16_t *pcm = NULL;
    size_t len = 0;
    int err = kanti_say(text, (uint32_t)seed, &pcm, &len);
    free(text);
    if (err != KANTI_OK) {
        kanti_free(pcm);
        return make_error(env, err);
    }

    ErlNifBinary out;
    size_t nbytes = len * sizeof(int16_t);
    if (!enif_alloc_binary(nbytes, &out)) {
        kanti_free(pcm);
        return make_error(env, KANTI_ERR_OOM);
    }
    memcpy(out.data, pcm, nbytes);
    kanti_free(pcm);
    return enif_make_tuple2(env, enif_make_atom(env, "ok"), enif_make_binary(env, &out));
}

static ERL_NIF_TERM nif_wav(ErlNifEnv *env, int argc, const ERL_NIF_TERM argv[]) {
    ErlNifBinary text_bin;
    unsigned int seed = 0;
    if (argc != 2 || !enif_inspect_binary(env, argv[0], &text_bin) || !enif_get_uint(env, argv[1], &seed)) {
        return enif_make_badarg(env);
    }
    char *text = bin_to_cstr(&text_bin);
    if (!text) return make_error(env, KANTI_ERR_OOM);

    uint8_t *wav = NULL;
    size_t len = 0;
    int err = kanti_wav(text, (uint32_t)seed, &wav, &len);
    free(text);
    if (err != KANTI_OK) {
        kanti_free(wav);
        return make_error(env, err);
    }

    ErlNifBinary out;
    if (!enif_alloc_binary(len, &out)) {
        kanti_free(wav);
        return make_error(env, KANTI_ERR_OOM);
    }
    memcpy(out.data, wav, len);
    kanti_free(wav);
    return enif_make_tuple2(env, enif_make_atom(env, "ok"), enif_make_binary(env, &out));
}

typedef struct {
    ErlNifPid pid;
    ErlNifEnv *msg_env;
    ERL_NIF_TERM ref_term;
    int oom;
} ex_stream_ctx;

static int ex_stream_cb(const int16_t *pcm, size_t count, void *user) {
    ex_stream_ctx *ctx = (ex_stream_ctx *)user;
    ErlNifBinary chunk;
    size_t nbytes = count * sizeof(int16_t);
    if (!enif_alloc_binary(nbytes, &chunk)) {
        ctx->oom = 1;
        return 1;
    }
    memcpy(chunk.data, pcm, nbytes);
    ERL_NIF_TERM msg = enif_make_tuple3(
        ctx->msg_env,
        enif_make_atom(ctx->msg_env, "kanti_chunk"),
        enif_make_copy(ctx->msg_env, ctx->ref_term),
        enif_make_binary(ctx->msg_env, &chunk)
    );
    enif_send(NULL, &ctx->pid, ctx->msg_env, msg);
    enif_clear_env(ctx->msg_env);
    return 0;
}

static ERL_NIF_TERM nif_stream_to(ErlNifEnv *env, int argc, const ERL_NIF_TERM argv[]) {
    ErlNifBinary text_bin;
    unsigned int seed = 0;
    ErlNifPid pid;
    if (argc != 4 || !enif_inspect_binary(env, argv[0], &text_bin) ||
        !enif_get_uint(env, argv[1], &seed) || !enif_get_local_pid(env, argv[2], &pid)) {
        return enif_make_badarg(env);
    }
    char *text = bin_to_cstr(&text_bin);
    if (!text) return make_error(env, KANTI_ERR_OOM);

    ex_stream_ctx ctx;
    ctx.pid = pid;
    ctx.msg_env = enif_alloc_env();
    ctx.ref_term = argv[3];
    ctx.oom = 0;

    int r = kanti_stream(text, (uint32_t)seed, ex_stream_cb, &ctx);
    free(text);
    enif_free_env(ctx.msg_env);

    if (ctx.oom) return make_error(env, KANTI_ERR_OOM);
    if (r < 0) return make_error(env, r);
    return enif_make_tuple2(env, enif_make_atom(env, "ok"), enif_make_int(env, r));
}

static ErlNifFunc nif_funcs[] = {
    {"version",   0, nif_version,   0},
    {"say_pcm",   2, nif_say_pcm,   ERL_NIF_DIRTY_JOB_CPU_BOUND},
    {"wav",       2, nif_wav,       ERL_NIF_DIRTY_JOB_CPU_BOUND},
    {"stream_to", 4, nif_stream_to, ERL_NIF_DIRTY_JOB_CPU_BOUND},
};

ERL_NIF_INIT(Elixir.KantiTts.Native, nif_funcs, NULL, NULL, NULL, NULL)
