#include <node_api.h>
#include <pthread.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include "kt.h"
#include "kt_long.h"

static pthread_mutex_t g_mu = PTHREAD_MUTEX_INITIALIZER;
static int g_inited = 0;

static void ensure_init_locked(void) {
    if (!g_inited) {
        kt_init();
        g_inited = 1;
    }
}

typedef struct {
    int16_t *data;
    int len;
    int cap;
} vec_t;

static void vec_sink(const int16_t *pcm, int n, void *user) {
    vec_t *v = (vec_t *)user;
    if (n <= 0) return;
    if (v->len + n > v->cap) {
        int next_cap = v->cap ? v->cap * 2 : 16384;
        while (next_cap < v->len + n) next_cap *= 2;
        int16_t *next = (int16_t *)realloc(v->data, (size_t)next_cap * sizeof(int16_t));
        if (!next) return;
        v->data = next;
        v->cap = next_cap;
    }
    memcpy(v->data + v->len, pcm, (size_t)n * sizeof(int16_t));
    v->len += n;
}

typedef struct {
    napi_env env;
    napi_value global;
    napi_value cb;
} stream_ctx_t;

static void stream_sink(const int16_t *pcm, int n, void *user) {
    stream_ctx_t *ctx = (stream_ctx_t *)user;
    if (n <= 0) return;
    void *dst = NULL;
    napi_value buf = NULL;
    napi_create_buffer_copy(ctx->env, (size_t)n * sizeof(int16_t), pcm, &dst, &buf);
    napi_value res = NULL;
    napi_call_function(ctx->env, ctx->global, ctx->cb, 1, &buf, &res);
}

static char *read_utf8(napi_env env, napi_value v) {
    size_t len = 0;
    napi_get_value_string_utf8(env, v, NULL, 0, &len);
    char *s = (char *)malloc(len + 1);
    napi_get_value_string_utf8(env, v, s, len + 1, &len);
    return s;
}

static napi_value fn_warm_up(napi_env env, napi_callback_info info) {
    (void)info;
    pthread_mutex_lock(&g_mu);
    ensure_init_locked();
    pthread_mutex_unlock(&g_mu);
    napi_value undef;
    napi_get_undefined(env, &undef);
    return undef;
}

static napi_value fn_say_buffer(napi_env env, napi_callback_info info) {
    size_t argc = 3;
    napi_value argv[3];
    napi_get_cb_info(env, info, &argc, argv, NULL, NULL);
    char *text = read_utf8(env, argv[0]);
    uint32_t seed = 0x5EED1234u;
    double speed = 1;
    if (argc >= 2) napi_get_value_uint32(env, argv[1], &seed);
    if (argc >= 3) napi_get_value_double(env, argv[2], &speed);

    vec_t v;
    memset(&v, 0, sizeof(v));
    pthread_mutex_lock(&g_mu);
    ensure_init_locked();
    kt_speed((float)speed);
    int total = kt_say_long(text, seed ? seed : 0x5EED1234u, vec_sink, &v);
    pthread_mutex_unlock(&g_mu);
    free(text);

    if (total <= 0 || v.len <= 0) {
        free(v.data);
        napi_throw_error(env, "SYNTHESIS_FAILED", "engine produced no speech");
        return NULL;
    }
    void *dst = NULL;
    napi_value buf = NULL;
    napi_create_buffer_copy(env, (size_t)v.len * sizeof(int16_t), v.data, &dst, &buf);
    free(v.data);
    return buf;
}

static napi_value fn_stream(napi_env env, napi_callback_info info) {
    size_t argc = 4;
    napi_value argv[4];
    napi_get_cb_info(env, info, &argc, argv, NULL, NULL);
    char *text = read_utf8(env, argv[0]);
    uint32_t seed = 0x5EED1234u;
    double speed = 1;
    napi_get_value_uint32(env, argv[1], &seed);
    napi_get_value_double(env, argv[3], &speed);

    stream_ctx_t ctx;
    ctx.env = env;
    napi_get_global(env, &ctx.global);
    ctx.cb = argv[2];

    pthread_mutex_lock(&g_mu);
    ensure_init_locked();
    kt_speed((float)speed);
    int total = kt_say_long(text, seed ? seed : 0x5EED1234u, stream_sink, &ctx);
    pthread_mutex_unlock(&g_mu);
    free(text);

    napi_value out;
    napi_create_int32(env, total, &out);
    return out;
}

static napi_value init(napi_env env, napi_value exports) {
    napi_property_descriptor props[] = {
        {"warmUp", NULL, fn_warm_up, NULL, NULL, NULL, napi_default, NULL},
        {"sayBuffer", NULL, fn_say_buffer, NULL, NULL, NULL, napi_default, NULL},
        {"stream", NULL, fn_stream, NULL, NULL, NULL, napi_default, NULL},
    };
    napi_define_properties(env, exports, 3, props);
    return exports;
}

NAPI_MODULE(NODE_GYP_MODULE_NAME, init)
