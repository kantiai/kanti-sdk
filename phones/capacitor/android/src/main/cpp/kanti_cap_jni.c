#include <jni.h>
#include <pthread.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include "kt.h"
#include "kt_long.h"

#define KANTI_EXPORT __attribute__((visibility("default")))

static pthread_mutex_t g_cap_mutex = PTHREAD_MUTEX_INITIALIZER;
static int g_cap_inited = 0;

static void ensure_init_locked(void) {
    if (!g_cap_inited) {
        kt_init();
        g_cap_inited = 1;
    }
}

typedef struct {
    int16_t *data;
    int len;
    int cap;
    int oom;
} cap_buf_t;

static void cap_sink(const int16_t *pcm, int n, void *user) {
    cap_buf_t *b = (cap_buf_t *)user;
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
} cap_stream_t;

static void cap_stream_sink(const int16_t *pcm, int n, void *user) {
    cap_stream_t *ctx = (cap_stream_t *)user;
    if (ctx->failed || n <= 0) return;
    JNIEnv *env = ctx->env;
    jsize bytes = (jsize)(n * 2);
    jbyteArray arr = (*env)->NewByteArray(env, bytes);
    if (!arr) {
        ctx->failed = 1;
        return;
    }
    (*env)->SetByteArrayRegion(env, arr, 0, bytes, (const jbyte *)pcm);
    (*env)->CallVoidMethod(env, ctx->listener, ctx->on_chunk, arr);
    (*env)->DeleteLocalRef(env, arr);
    if ((*env)->ExceptionCheck(env)) {
        ctx->failed = 1;
    }
}

KANTI_EXPORT JNIEXPORT void JNICALL
Java_com_kantiai_capacitor_KantiCapNative_nativeInit(JNIEnv *env, jclass cls) {
    (void)env; (void)cls;
    pthread_mutex_lock(&g_cap_mutex);
    ensure_init_locked();
    pthread_mutex_unlock(&g_cap_mutex);
}

KANTI_EXPORT JNIEXPORT jbyteArray JNICALL
Java_com_kantiai_capacitor_KantiCapNative_nativeSayBytes(
    JNIEnv *env, jclass cls, jstring jtext, jint seed, jfloat speed
) {
    (void)cls;
    if (!jtext) return NULL;
    const char *utf = (*env)->GetStringUTFChars(env, jtext, NULL);
    if (!utf) return NULL;
    cap_buf_t buf;
    memset(&buf, 0, sizeof(buf));
    uint32_t use_seed = seed != 0 ? (uint32_t)seed : 0x5EED1234u;
    pthread_mutex_lock(&g_cap_mutex);
    ensure_init_locked();
    kt_speed(speed);
    int total = kt_say_long(utf, use_seed, cap_sink, &buf);
    pthread_mutex_unlock(&g_cap_mutex);
    (*env)->ReleaseStringUTFChars(env, jtext, utf);

    if (buf.oom || total <= 0 || buf.len <= 0) {
        free(buf.data);
        return NULL;
    }
    jsize bytes = (jsize)(buf.len * 2);
    jbyteArray out = (*env)->NewByteArray(env, bytes);
    if (out) {
        (*env)->SetByteArrayRegion(env, out, 0, bytes, (const jbyte *)buf.data);
    }
    free(buf.data);
    return out;
}

KANTI_EXPORT JNIEXPORT jint JNICALL
Java_com_kantiai_capacitor_KantiCapNative_nativeStreamBytes(
    JNIEnv *env, jclass cls, jstring jtext, jint seed, jfloat speed, jobject listener
) {
    (void)cls;
    if (!jtext || !listener) return -1;

    jclass listenerCls = (*env)->FindClass(env, "com/kantiai/capacitor/KantiCapNative$ChunkListener");
    if (!listenerCls) {
        (*env)->ExceptionClear(env);
        listenerCls = (*env)->GetObjectClass(env, listener);
    }
    if (!listenerCls) return -1;
    jmethodID on_chunk = (*env)->GetMethodID(env, listenerCls, "onChunk", "([B)V");
    (*env)->DeleteLocalRef(env, listenerCls);
    if (!on_chunk) return -1;

    const char *utf = (*env)->GetStringUTFChars(env, jtext, NULL);
    if (!utf) return -1;

    cap_stream_t ctx;
    ctx.env = env;
    ctx.listener = listener;
    ctx.on_chunk = on_chunk;
    ctx.failed = 0;

    uint32_t use_seed = seed != 0 ? (uint32_t)seed : 0x5EED1234u;
    pthread_mutex_lock(&g_cap_mutex);
    ensure_init_locked();
    kt_speed(speed);
    int total = kt_say_long(utf, use_seed, cap_stream_sink, &ctx);
    pthread_mutex_unlock(&g_cap_mutex);
    (*env)->ReleaseStringUTFChars(env, jtext, utf);

    if (ctx.failed || total <= 0) return -1;
    return (jint)total;
}
