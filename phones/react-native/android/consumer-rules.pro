-keep class com.kantiai.rn.KantiRnNative { *; }
-keep class com.kantiai.rn.KantiRnNative$* { *; }
-keep interface com.kantiai.rn.KantiRnNative$ChunkListener { *; }
-keep class * implements com.kantiai.rn.KantiRnNative$ChunkListener {
    public void onChunk(byte[]);
}
-keep class com.kantiai.rn.KantiTtsModule { *; }
-keep class com.kantiai.rn.KantiTtsPackage { *; }
-keep class com.kantiai.rn.KantiTtsExpoModule { *; }
-keepclassmembers class com.kantiai.rn.KantiRnNative {
    native <methods>;
}
