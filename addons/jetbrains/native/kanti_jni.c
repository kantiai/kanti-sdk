#include <jni.h>
#include <stdint.h>
#include <stdlib.h>
#include "kanti_lib.h"

static void throw_by_name(JNIEnv *env, const char *cls_name, const char *msg) {
    jclass cls = (*env)->FindClass(env, cls_name);
    if (cls) {
        (*env)->ThrowNew(env, cls, msg);
    }
}

JNIEXPORT void JNICALL Java_com_kantiai_jetbrains_KantiNative_nativeInit(JNIEnv *env, jclass cls) {
    (void)env;
    (void)cls;
    kanti_init();
}

JNIEXPORT jshortArray JNICALL Java_com_kantiai_jetbrains_KantiNative_nativeSay(
    JNIEnv *env, jclass cls, jstring jtext, jint seed
) {
    (void)cls;
    if (!jtext) {
        throw_by_name(env, "com/kantiai/jetbrains/KantiEmptyTextException", "Text to speak must not be empty.");
        return NULL;
    }
    const char *text = (*env)->GetStringUTFChars(env, jtext, NULL);
    if (!text) return NULL;

    int16_t *pcm = NULL;
    int samples = kanti_say_pcm(text, (uint32_t)seed, &pcm);
    (*env)->ReleaseStringUTFChars(env, jtext, text);

    if (samples == KANTI_ERR_EMPTY) {
        throw_by_name(env, "com/kantiai/jetbrains/KantiEmptyTextException", "Text to speak must not be empty.");
        return NULL;
    }
    if (samples <= 0 || !pcm) {
        throw_by_name(env, "com/kantiai/jetbrains/KantiSynthesisException", "Kanti Tiny could not synthesize text.");
        return NULL;
    }

    jshortArray arr = (*env)->NewShortArray(env, samples);
    if (arr) {
        (*env)->SetShortArrayRegion(env, arr, 0, samples, (const jshort *)pcm);
    }
    kanti_free(pcm);
    return arr;
}

JNIEXPORT jbyteArray JNICALL Java_com_kantiai_jetbrains_KantiNative_nativeSayWav(
    JNIEnv *env, jclass cls, jstring jtext, jint seed
) {
    (void)cls;
    if (!jtext) {
        throw_by_name(env, "com/kantiai/jetbrains/KantiEmptyTextException", "Text to speak must not be empty.");
        return NULL;
    }
    const char *text = (*env)->GetStringUTFChars(env, jtext, NULL);
    if (!text) return NULL;

    uint8_t *wav = NULL;
    int len = kanti_say_wav(text, (uint32_t)seed, &wav);
    (*env)->ReleaseStringUTFChars(env, jtext, text);

    if (len == KANTI_ERR_EMPTY) {
        throw_by_name(env, "com/kantiai/jetbrains/KantiEmptyTextException", "Text to speak must not be empty.");
        return NULL;
    }
    if (len <= 0 || !wav) {
        throw_by_name(env, "com/kantiai/jetbrains/KantiSynthesisException", "Kanti Tiny could not synthesize WAV.");
        return NULL;
    }

    jbyteArray arr = (*env)->NewByteArray(env, len);
    if (arr) {
        (*env)->SetByteArrayRegion(env, arr, 0, len, (const jbyte *)wav);
    }
    kanti_free(wav);
    return arr;
}

typedef struct {
    JNIEnv *env;
    jobject callback;
    jmethodID method;
} jni_stream_ctx;

static int jni_stream_cb(const int16_t *pcm, int n, void *user) {
    jni_stream_ctx *ctx = (jni_stream_ctx *)user;
    if ((*ctx->env)->ExceptionCheck(ctx->env)) return 1;
    jshortArray chunk = (*ctx->env)->NewShortArray(ctx->env, n);
    if (!chunk) return 1;
    (*ctx->env)->SetShortArrayRegion(ctx->env, chunk, 0, n, (const jshort *)pcm);
    jboolean cont = (*ctx->env)->CallBooleanMethod(ctx->env, ctx->callback, ctx->method, chunk);
    (*ctx->env)->DeleteLocalRef(ctx->env, chunk);
    if ((*ctx->env)->ExceptionCheck(ctx->env)) return 1;
    return cont ? 0 : 1;
}

JNIEXPORT jint JNICALL Java_com_kantiai_jetbrains_KantiNative_nativeStream(
    JNIEnv *env, jclass cls, jstring jtext, jint seed, jobject callback
) {
    (void)cls;
    if (!jtext) {
        throw_by_name(env, "com/kantiai/jetbrains/KantiEmptyTextException", "Text to speak must not be empty.");
        return -2;
    }
    jclass cb_cls = (*env)->GetObjectClass(env, callback);
    jmethodID mid = (*env)->GetMethodID(env, cb_cls, "onSamples", "([S)Z");
    if (!mid) return -1;

    const char *text = (*env)->GetStringUTFChars(env, jtext, NULL);
    if (!text) return -1;

    jni_stream_ctx ctx = { env, callback, mid };
    int rc = kanti_stream(text, (uint32_t)seed, jni_stream_cb, &ctx);
    (*env)->ReleaseStringUTFChars(env, jtext, text);

    if (rc == KANTI_ERR_EMPTY && !(*env)->ExceptionCheck(env)) {
        throw_by_name(env, "com/kantiai/jetbrains/KantiEmptyTextException", "Text to speak must not be empty.");
    } else if (rc < 0 && !(*env)->ExceptionCheck(env)) {
        throw_by_name(env, "com/kantiai/jetbrains/KantiSynthesisException", "Kanti Tiny stream synthesis failed.");
    }
    return rc;
}
