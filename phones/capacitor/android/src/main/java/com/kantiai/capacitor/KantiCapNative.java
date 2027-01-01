package com.kantiai.capacitor;

final class KantiCapNative {
    static {
        System.loadLibrary("kanti_cap_jni");
    }

    interface ChunkListener {
        void onChunk(byte[] pcmBytes);
    }

    static native void nativeInit();
    static native byte[] nativeSayBytes(String text, int seed, float speed);
    static native int nativeStreamBytes(String text, int seed, float speed, ChunkListener listener);
}
