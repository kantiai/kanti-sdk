#include <jni.h>
#include <cstdint>
#include <string>
#include "KantiTtsCore.hpp"

extern "C" {

JNIEXPORT void JNICALL
Java_com_kantiai_rn_KantiRnNative_nativeInit(JNIEnv *env, jobject thiz) {
    (void)env;
    (void)thiz;
    kanti::warmUp();
}

JNIEXPORT jbyteArray JNICALL
Java_com_kantiai_rn_KantiRnNative_nativeSayBytes(
    JNIEnv *env,
    jobject thiz,
    jstring jtext,
    jint seed,
    jfloat speed
) {
    (void)thiz;
    if (!jtext) return nullptr;
    const char *utf = env->GetStringUTFChars(jtext, nullptr);
    if (!utf) return nullptr;
    std::string text(utf);
    env->ReleaseStringUTFChars(jtext, utf);

    try {
        auto pcm = kanti::sayPcm(text, static_cast<uint32_t>(seed), speed);
        jsize byteLen = static_cast<jsize>(pcm.size() * sizeof(int16_t));
        jbyteArray out = env->NewByteArray(byteLen);
        if (out) {
            env->SetByteArrayRegion(
                out,
                0,
                byteLen,
                reinterpret_cast<const jbyte *>(pcm.data())
            );
        }
        return out;
    } catch (...) {
        return nullptr;
    }
}

JNIEXPORT jint JNICALL
Java_com_kantiai_rn_KantiRnNative_nativeStreamBytes(
    JNIEnv *env,
    jobject thiz,
    jstring jtext,
    jint seed,
    jfloat speed,
    jobject listener
) {
    (void)thiz;
    if (!jtext || !listener) return -1;

    jclass cls = env->FindClass("com/kantiai/rn/KantiRnNative$ChunkListener");
    if (!cls) {
        env->ExceptionClear();
        cls = env->GetObjectClass(listener);
    }
    if (!cls) return -1;
    jmethodID onChunk = env->GetMethodID(cls, "onChunk", "([B)V");
    env->DeleteLocalRef(cls);
    if (!onChunk) return -1;

    const char *utf = env->GetStringUTFChars(jtext, nullptr);
    if (!utf) return -1;
    std::string text(utf);
    env->ReleaseStringUTFChars(jtext, utf);

    bool failed = false;
    try {
        int total = kanti::streamPcm(
            text,
            static_cast<uint32_t>(seed),
            [&](const int16_t *pcm, int count) {
                if (failed || count <= 0) return;
                jsize byteLen = static_cast<jsize>(count * sizeof(int16_t));
                jbyteArray arr = env->NewByteArray(byteLen);
                if (!arr) {
                    failed = true;
                    return;
                }
                env->SetByteArrayRegion(arr, 0, byteLen, reinterpret_cast<const jbyte *>(pcm));
                env->CallVoidMethod(listener, onChunk, arr);
                env->DeleteLocalRef(arr);
                if (env->ExceptionCheck()) {
                    failed = true;
                }
            },
            speed
        );
        return (failed || total <= 0) ? -1 : static_cast<jint>(total);
    } catch (...) {
        return -1;
    }
}

} // extern "C"
