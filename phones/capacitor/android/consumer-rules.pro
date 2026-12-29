-keep class com.kantiai.capacitor.KantiCapNative { *; }
-keep class com.kantiai.capacitor.KantiCapNative$* { *; }
-keep interface com.kantiai.capacitor.KantiCapNative$ChunkListener { *; }
-keep class * implements com.kantiai.capacitor.KantiCapNative$ChunkListener {
    public void onChunk(byte[]);
}
-keep class com.kantiai.capacitor.KantiTtsPlugin { *; }
-keepclassmembers class com.kantiai.capacitor.KantiCapNative {
    native <methods>;
}
