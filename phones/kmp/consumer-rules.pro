-keep class com.kantiai.kmp.KantiJniBridge { *; }
-keep class com.kantiai.kmp.KantiJniBridge$* { *; }
-keep interface com.kantiai.kmp.KantiJniBridge$ChunkListener { *; }
-keep class * implements com.kantiai.kmp.KantiJniBridge$ChunkListener {
    public void onChunk(short[]);
}
-keep class com.kantiai.kmp.KantiKmpInitProvider { *; }
-keepclassmembers class com.kantiai.kmp.KantiJniBridge {
    native <methods>;
}
