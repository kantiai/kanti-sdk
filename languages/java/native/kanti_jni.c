#include <jni.h>
#include "kanti.h"

#include <stdint.h>
#include <stdlib.h>

static void throw_kanti_exception(JNIEnv *env, int err) {
    jclass cls = (*env)->FindClass(env, "com/kantiai/kanti/KantiException");
    if (!cls) return;
    jmethodID ctor = (*env)->GetMethodID(env, cls, "<init>", "(ILjava/lang/String;)V");
    if (!ctor) return;
    jstring msg = (*env)->NewStringUTF(env, kanti_strerror(err));
    jthrowable ex = (jthrowable)(*env)->NewObject(env, cls, ctor, (jint)err, msg);
    if (ex) (*env)->Throw(env, ex);
}

JNIEXPORT jstring JNICALL
Java_com_kantiai_kanti_Kanti_nativeVersion(JNIEnv *env, jclass cls) {
    (void)cls;
    return (*env)->NewStringUTF(env, kanti_version());
}

JNIEXPORT jint JNICALL
Java_com_kantiai_kanti_Kanti_nativeInit(JNIEnv *env, jclass cls) {
    (void)env;
    (void)cls;
    return (jint)kanti_init();
}

JNIEXPORT jshortArray JNICALL
Java_com_kantiai_kanti_Kanti_nativeSay(JNIEnv *env, jclass cls, jstring jtext, jint jseed) {
    (void)cls;
    if (!jtext) {
        throw_kanti_exception(env, KANTI_ERR_INVALID_ARG);
        return NULL;
    }
    const char *text = (*env)->GetStringUTFChars(env, jtext, NULL);
    if (!text) return NULL;

    int16_t *pcm = NULL;
    size_t len = 0;
    int err = kanti_say(text, (uint32_t)jseed, &pcm, &len);
    (*env)->ReleaseStringUTFChars(env, jtext, text);

    if (err != KANTI_OK) {
        kanti_free(pcm);
        throw_kanti_exception(env, err);
        return NULL;
    }

    jshortArray arr = (*env)->NewShortArray(env, (jsize)len);
    if (arr) {
        (*env)->SetShortArrayRegion(env, arr, 0, (jsize)len, (const jshort *)pcm);
    }
    kanti_free(pcm);
    return arr;
}

JNIEXPORT jbyteArray JNICALL
Java_com_kantiai_kanti_Kanti_nativeWav(JNIEnv *env, jclass cls, jstring jtext, jint jseed) {
    (void)cls;
    if (!jtext) {
        throw_kanti_exception(env, KANTI_ERR_INVALID_ARG);
        return NULL;
    }
    const char *text = (*env)->GetStringUTFChars(env, jtext, NULL);
    if (!text) return NULL;

    uint8_t *wav = NULL;
    size_t len = 0;
    int err = kanti_wav(text, (uint32_t)jseed, &wav, &len);
    (*env)->ReleaseStringUTFChars(env, jtext, text);

    if (err != KANTI_OK) {
        kanti_free(wav);
        throw_kanti_exception(env, err);
        return NULL;
    }

    jbyteArray arr = (*env)->NewByteArray(env, (jsize)len);
    if (arr) {
        (*env)->SetByteArrayRegion(env, arr, 0, (jsize)len, (const jbyte *)wav);
    }
    kanti_free(wav);
    return arr;
}

typedef struct {
    JNIEnv *env;
    jobject consumer;
    jmethodID accept_mid;
    int exception_thrown;
} jni_stream_ctx;

static int jni_stream_trampoline(const int16_t *pcm, size_t count, void *user) {
    jni_stream_ctx *ctx = (jni_stream_ctx *)user;
    JNIEnv *env = ctx->env;

    jshortArray chunk = (*env)->NewShortArray(env, (jsize)count);
    if (!chunk) {
        ctx->exception_thrown = 1;
        return 1;
    }
    (*env)->SetShortArrayRegion(env, chunk, 0, (jsize)count, (const jshort *)pcm);
    jboolean cont = (*env)->CallBooleanMethod(env, ctx->consumer, ctx->accept_mid, chunk);
    (*env)->DeleteLocalRef(env, chunk);

    if ((*env)->ExceptionCheck(env)) {
        ctx->exception_thrown = 1;
        return 1;
    }
    return cont ? 0 : 1;
}

JNIEXPORT jint JNICALL
Java_com_kantiai_kanti_Kanti_nativeStream(JNIEnv *env, jclass cls, jstring jtext, jint jseed, jobject consumer) {
    (void)cls;
    if (!jtext || !consumer) {
        throw_kanti_exception(env, KANTI_ERR_INVALID_ARG);
        return KANTI_ERR_INVALID_ARG;
    }
    jclass ccls = (*env)->GetObjectClass(env, consumer);
    jmethodID mid = (*env)->GetMethodID(env, ccls, "onSamples", "([S)Z");
    if (!mid) return KANTI_ERR_INVALID_ARG;

    const char *text = (*env)->GetStringUTFChars(env, jtext, NULL);
    if (!text) return KANTI_ERR_OOM;

    jni_stream_ctx ctx;
    ctx.env = env;
    ctx.consumer = consumer;
    ctx.accept_mid = mid;
    ctx.exception_thrown = 0;

    int r = kanti_stream(text, (uint32_t)jseed, jni_stream_trampoline, &ctx);
    (*env)->ReleaseStringUTFChars(env, jtext, text);

    if (ctx.exception_thrown) return r;
    if (r < 0) {
        throw_kanti_exception(env, r);
        return r;
    }
    return (jint)r;
}
