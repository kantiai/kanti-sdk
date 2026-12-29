-keep class com.kantiai.tts.KantiNative { *; }
-keep class com.kantiai.tts.KantiNative$* { *; }
-keep interface com.kantiai.tts.KantiNative$ChunkListener { *; }
-keep class * implements com.kantiai.tts.KantiNative$ChunkListener {
    public void onChunk(short[]);
}
-keep class com.kantiai.tts.KantiInitProvider { *; }
-keepclassmembers class com.kantiai.tts.KantiNative {
    native <methods>;
}
