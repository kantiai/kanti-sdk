#include <jni.h>
#include <pthread.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include "kt.h"

#define KANTI_EXPORT __attribute__((visibility("default")))

static pthread_mutex_t g_kmp_mu = PTHREAD_MUTEX_INITIALIZER;
static int g_kmp_inited = 0;

static void ensure_init_locked(void) {
    if (!g_kmp_inited) {
        kt_init();
        g_kmp_inited = 1;
    }
}

typedef struct {
    int16_t *data;
    int len;
    int cap;
    int oom;
} kmp_buf_t;

static void kmp_sink(const int16_t *pcm, int n, void *user) {
    kmp_buf_t *b = (kmp_buf_t *)user;
    if (b->oom || n <= 0) return;
    if (b->len + n > b->cap) {
        int next_cap = b->cap ? b->cap * 2 : 16384;
        while (next_cap < b->len + n) next_cap *= 2;
        int16_t *next = (int16_t *)realloc(b->data, (size_t)next_cap * sizeof(int16_t));
        if (!next) { b->oom = 1; return; }
        b->data = next;
        b->cap = next_cap;
    }
    memcpy(b->data + b->len, pcm, (size_t)n * sizeof(int16_t));
    b->len += n;
}

typedef struct {
    JNIEnv *env;
    jobject listener;
    jmethodID on_chunk;
    int failed;
} kmp_stream_t;

static void kmp_stream_sink(const int16_t *pcm, int n, void *user) {
    kmp_stream_t *ctx = (kmp_stream_t *)user;
    if (ctx->failed || n <= 0) return;
    JNIEnv *env = ctx->env;
    jshortArray arr = (*env)->NewShortArray(env, (jsize)n);
    if (!arr) { ctx->failed = 1; return; }
    (*env)->SetShortArrayRegion(env, arr, 0, (jsize)n, (const jshort *)pcm);
    (*env)->CallVoidMethod(env, ctx->listener, ctx->on_chunk, arr);
    (*env)->DeleteLocalRef(env, arr);
    if ((*env)->ExceptionCheck(env)) ctx->failed = 1;
}

KANTI_EXPORT JNIEXPORT void JNICALL
Java_com_kantiai_kmp_KantiJniBridge_nativeInit(JNIEnv *env, jobject thiz) {
    (void)env; (void)thiz;
    pthread_mutex_lock(&g_kmp_mu);
    ensure_init_locked();
    pthread_mutex_unlock(&g_kmp_mu);
}

KANTI_EXPORT JNIEXPORT jshortArray JNICALL
Java_com_kantiai_kmp_KantiJniBridge_nativeSay(JNIEnv *env, jobject thiz, jstring jtext, jint seed) {
    (void)thiz;
    if (!jtext) return NULL;
    const char *utf = (*env)->GetStringUTFChars(env, jtext, NULL);
    if (!utf) return NULL;
    kmp_buf_t buf;
    memset(&buf, 0, sizeof(buf));
    uint32_t use_seed = seed != 0 ? (uint32_t)seed : 0x5EED1234u;

    pthread_mutex_lock(&g_kmp_mu);
    ensure_init_locked();
    int total = kt_say(utf, use_seed, kmp_sink, &buf);
    pthread_mutex_unlock(&g_kmp_mu);
    (*env)->ReleaseStringUTFChars(env, jtext, utf);

    if (buf.oom || total <= 0 || buf.len <= 0) {
        free(buf.data);
        return NULL;
    }
    jshortArray out = (*env)->NewShortArray(env, (jsize)buf.len);
    if (out) {
        (*env)->SetShortArrayRegion(env, out, 0, (jsize)buf.len, (const jshort *)buf.data);
    }
    free(buf.data);
    return out;
}

KANTI_EXPORT JNIEXPORT jint JNICALL
Java_com_kantiai_kmp_KantiJniBridge_nativeStream(
    JNIEnv *env, jobject thiz, jstring jtext, jint seed, jobject listener
) {
    (void)thiz;
    if (!jtext || !listener) return -1;
    jclass cls = (*env)->FindClass(env, "com/kantiai/kmp/KantiJniBridge$ChunkListener");
    if (!cls) {
        (*env)->ExceptionClear(env);
        cls = (*env)->GetObjectClass(env, listener);
    }
    if (!cls) return -1;
    jmethodID on_chunk = (*env)->GetMethodID(env, cls, "onChunk", "([S)V");
    (*env)->DeleteLocalRef(env, cls);
    if (!on_chunk) return -1;

    const char *utf = (*env)->GetStringUTFChars(env, jtext, NULL);
    if (!utf) return -1;

    kmp_stream_t ctx = { env, listener, on_chunk, 0 };
    uint32_t use_seed = seed != 0 ? (uint32_t)seed : 0x5EED1234u;

    pthread_mutex_lock(&g_kmp_mu);
    ensure_init_locked();
    int total = kt_say(utf, use_seed, kmp_stream_sink, &ctx);
    pthread_mutex_unlock(&g_kmp_mu);
    (*env)->ReleaseStringUTFChars(env, jtext, utf);

    return (ctx.failed || total <= 0) ? -1 : (jint)total;
}
