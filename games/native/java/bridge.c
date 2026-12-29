#if defined(_WIN32) && !defined(JNIEXPORT)
#define JNIEXPORT __declspec(dllexport)
#endif
#include <jni.h>
#include <stdint.h>
extern int voice_render(const char*,uint32_t,void(*)(const int16_t*,int,void*),void*);
typedef struct {JNIEnv* env; jobject sink; jmethodID accept;} State;
static void send(const int16_t* samples,int count,void* ctx){
    State *s=ctx;
    JNIEnv* e=s->env;
    if((*e)->ExceptionCheck(e))return;
    jshortArray block=(*e)->NewShortArray(e,count);
    if(!block)return;
    (*e)->SetShortArrayRegion(e,block,0,count,samples);
    if(!(*e)->ExceptionCheck(e))(*e)->CallVoidMethod(e,s->sink,s->accept,block);
    (*e)->DeleteLocalRef(e,block);
}
JNIEXPORT jint JNICALL Java_io_kantiai_Voice_render(JNIEnv* e,jclass cls,jstring text,jint seed,jobject sink){
    jclass c=(*e)->GetObjectClass(e,sink);
    if(!c)return -1;
    State state={e,sink,(*e)->GetMethodID(e,c,"accept","(Ljava/lang/Object;)V")};
    if(!state.accept)return -1;
    const char *s=(*e)->GetStringUTFChars(e,text,0);
    if(!s)return -1;
    int result=voice_render(s,seed,send,&state);
    (*e)->ReleaseStringUTFChars(e,text,s);
    return result;
}
