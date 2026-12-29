#include <jni.h>
#include <stdint.h>
#include "kanti_lib.h"

static void throw_cls(JNIEnv *env, const char *name, const char *msg) {
    jclass cls = (*env)->FindClass(env, name);
    if (cls) (*env)->ThrowNew(env, cls, msg);
}

JNIEXPORT void JNICALL Java_com_kantiai_processing_KantiTTS_nativeInit(JNIEnv *env, jclass cls) {
    (void)env; (void)cls;
    kanti_init();
}

JNIEXPORT jshortArray JNICALL Java_com_kantiai_processing_KantiTTS_nativeSay(
    JNIEnv *env, jclass cls, jstring jtext, jint seed
) {
    (void)cls;
    if (!jtext) {
        throw_cls(env, "com/kantiai/processing/KantiEmptyTextException", "Text to speak must not be empty.");
        return NULL;
    }
    const char *text = (*env)->GetStringUTFChars(env, jtext, NULL);
    if (!text) return NULL;
    int16_t *pcm = NULL;
    int n = kanti_say_pcm(text, (uint32_t)seed, &pcm);
    (*env)->ReleaseStringUTFChars(env, jtext, text);
    if (n == KANTI_ERR_EMPTY) {
        throw_cls(env, "com/kantiai/processing/KantiEmptyTextException", "Text to speak must not be empty.");
        return NULL;
    }
    if (n <= 0 || !pcm) {
        throw_cls(env, "java/lang/RuntimeException", "Kanti Tiny synthesis failed.");
        return NULL;
    }
    jshortArray out = (*env)->NewShortArray(env, n);
    if (out) (*env)->SetShortArrayRegion(env, out, 0, n, (const jshort *)pcm);
    kanti_free(pcm);
    return out;
}

JNIEXPORT jbyteArray JNICALL Java_com_kantiai_processing_KantiTTS_nativeSayWav(
    JNIEnv *env, jclass cls, jstring jtext, jint seed
) {
    (void)cls;
    if (!jtext) {
        throw_cls(env, "com/kantiai/processing/KantiEmptyTextException", "Text to speak must not be empty.");
        return NULL;
    }
    const char *text = (*env)->GetStringUTFChars(env, jtext, NULL);
    if (!text) return NULL;
    uint8_t *wav = NULL;
    int n = kanti_say_wav(text, (uint32_t)seed, &wav);
    (*env)->ReleaseStringUTFChars(env, jtext, text);
    if (n == KANTI_ERR_EMPTY) {
        throw_cls(env, "com/kantiai/processing/KantiEmptyTextException", "Text to speak must not be empty.");
        return NULL;
    }
    if (n <= 0 || !wav) {
        throw_cls(env, "java/lang/RuntimeException", "Kanti Tiny WAV synthesis failed.");
        return NULL;
    }
    jbyteArray out = (*env)->NewByteArray(env, n);
    if (out) (*env)->SetByteArrayRegion(env, out, 0, n, (const jbyte *)wav);
    kanti_free(wav);
    return out;
}
