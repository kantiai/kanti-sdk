package com.kantiai.kanti;

import java.lang.foreign.Arena;
import java.lang.foreign.FunctionDescriptor;
import java.lang.foreign.Linker;
import java.lang.foreign.MemorySegment;
import java.lang.foreign.SymbolLookup;
import java.lang.foreign.ValueLayout;
import java.lang.invoke.MethodHandle;
import java.lang.invoke.MethodHandles;
import java.lang.invoke.MethodType;
import java.nio.file.Path;

/**
 * Kanti Tiny binding for Java 22+ using the Foreign Function & Memory (FFM) API over libkanti.
 */
public final class KantiFFM {
    public static final int SAMPLE_RATE = 24000;
    public static final int DEFAULT_SEED = 0x5EED1234;

    private final MethodHandle hVersion;
    private final MethodHandle hSay;
    private final MethodHandle hWav;
    private final MethodHandle hStream;
    private final MethodHandle hFree;
    private final MethodHandle hStrerror;
    private final Linker linker;

    public KantiFFM(Path libkantiPath) {
        this.linker = Linker.nativeLinker();
        SymbolLookup lookup = SymbolLookup.libraryLookup(libkantiPath, Arena.global());

        this.hVersion = linker.downcallHandle(
            lookup.find("kanti_version").orElseThrow(),
            FunctionDescriptor.of(ValueLayout.ADDRESS)
        );
        this.hStrerror = linker.downcallHandle(
            lookup.find("kanti_strerror").orElseThrow(),
            FunctionDescriptor.of(ValueLayout.ADDRESS, ValueLayout.JAVA_INT)
        );
        this.hFree = linker.downcallHandle(
            lookup.find("kanti_free").orElseThrow(),
            FunctionDescriptor.ofVoid(ValueLayout.ADDRESS)
        );
        this.hSay = linker.downcallHandle(
            lookup.find("kanti_say").orElseThrow(),
            FunctionDescriptor.of(ValueLayout.JAVA_INT, ValueLayout.ADDRESS, ValueLayout.JAVA_INT, ValueLayout.ADDRESS, ValueLayout.ADDRESS)
        );
        this.hWav = linker.downcallHandle(
            lookup.find("kanti_wav").orElseThrow(),
            FunctionDescriptor.of(ValueLayout.JAVA_INT, ValueLayout.ADDRESS, ValueLayout.JAVA_INT, ValueLayout.ADDRESS, ValueLayout.ADDRESS)
        );
        this.hStream = linker.downcallHandle(
            lookup.find("kanti_stream").orElseThrow(),
            FunctionDescriptor.of(ValueLayout.JAVA_INT, ValueLayout.ADDRESS, ValueLayout.JAVA_INT, ValueLayout.ADDRESS, ValueLayout.ADDRESS)
        );
    }

    public String version() {
        try {
            MemorySegment p = (MemorySegment) hVersion.invokeExact();
            return p.reinterpret(64).getString(0);
        } catch (Throwable t) {
            throw new RuntimeException(t);
        }
    }

    private String strerror(int err) {
        try {
            MemorySegment p = (MemorySegment) hStrerror.invokeExact(err);
            return p.reinterpret(128).getString(0);
        } catch (Throwable t) {
            return "error " + err;
        }
    }

    public short[] say(String text) {
        return say(text, DEFAULT_SEED);
    }

    public short[] say(String text, int seed) {
        if (text == null) throw new KantiException(KantiException.ERR_INVALID_ARG, "text must not be null");
        if (text.trim().isEmpty()) throw new KantiException(KantiException.ERR_EMPTY_TEXT, "text must not be empty");
        try (Arena arena = Arena.ofConfined()) {
            MemorySegment ctext = arena.allocateFrom(text);
            MemorySegment outPtr = arena.allocate(ValueLayout.ADDRESS);
            MemorySegment outLen = arena.allocate(ValueLayout.JAVA_LONG);
            int err = (int) hSay.invokeExact(ctext, seed, outPtr, outLen);
            if (err != 0) throw new KantiException(err, strerror(err));
            MemorySegment buf = outPtr.get(ValueLayout.ADDRESS, 0);
            long len = outLen.get(ValueLayout.JAVA_LONG, 0);
            try {
                short[] res = buf.reinterpret(len * 2L).toArray(ValueLayout.JAVA_SHORT);
                return res;
            } finally {
                hFree.invokeExact(buf);
            }
        } catch (KantiException ke) {
            throw ke;
        } catch (Throwable t) {
            throw new RuntimeException(t);
        }
    }

    public byte[] wav(String text) {
        return wav(text, DEFAULT_SEED);
    }

    public byte[] wav(String text, int seed) {
        if (text == null) throw new KantiException(KantiException.ERR_INVALID_ARG, "text must not be null");
        if (text.trim().isEmpty()) throw new KantiException(KantiException.ERR_EMPTY_TEXT, "text must not be empty");
        try (Arena arena = Arena.ofConfined()) {
            MemorySegment ctext = arena.allocateFrom(text);
            MemorySegment outPtr = arena.allocate(ValueLayout.ADDRESS);
            MemorySegment outLen = arena.allocate(ValueLayout.JAVA_LONG);
            int err = (int) hWav.invokeExact(ctext, seed, outPtr, outLen);
            if (err != 0) throw new KantiException(err, strerror(err));
            MemorySegment buf = outPtr.get(ValueLayout.ADDRESS, 0);
            long len = outLen.get(ValueLayout.JAVA_LONG, 0);
            try {
                return buf.reinterpret(len).toArray(ValueLayout.JAVA_BYTE);
            } finally {
                hFree.invokeExact(buf);
            }
        } catch (KantiException ke) {
            throw ke;
        } catch (Throwable t) {
            throw new RuntimeException(t);
        }
    }

    private static final class StreamBridge {
        final SampleConsumer consumer;
        Throwable failure;
        StreamBridge(SampleConsumer consumer) { this.consumer = consumer; }
        int accept(MemorySegment pcm, long count, MemorySegment user) {
            try {
                short[] arr = pcm.reinterpret(count * 2L).toArray(ValueLayout.JAVA_SHORT);
                return consumer.onSamples(arr) ? 0 : 1;
            } catch (Throwable t) {
                failure = t;
                return 1;
            }
        }
    }

    public int stream(String text, SampleConsumer onSamples) {
        return stream(text, DEFAULT_SEED, onSamples);
    }

    public int stream(String text, int seed, SampleConsumer onSamples) {
        if (text == null || onSamples == null) {
            throw new KantiException(KantiException.ERR_INVALID_ARG, "text and callback must not be null");
        }
        if (text.trim().isEmpty()) {
            throw new KantiException(KantiException.ERR_EMPTY_TEXT, "text must not be empty");
        }
        try (Arena arena = Arena.ofConfined()) {
            StreamBridge bridge = new StreamBridge(onSamples);
            MethodHandle target = MethodHandles.lookup().findVirtual(
                StreamBridge.class,
                "accept",
                MethodType.methodType(int.class, MemorySegment.class, long.class, MemorySegment.class)
            ).bindTo(bridge);
            FunctionDescriptor cbDesc = FunctionDescriptor.of(
                ValueLayout.JAVA_INT,
                ValueLayout.ADDRESS,
                ValueLayout.JAVA_LONG,
                ValueLayout.ADDRESS
            );
            MemorySegment upcall = linker.upcallStub(target, cbDesc, arena);
            MemorySegment ctext = arena.allocateFrom(text);
            int r = (int) hStream.invokeExact(ctext, seed, upcall, MemorySegment.NULL);
            if (bridge.failure != null) throw new RuntimeException(bridge.failure);
            if (r < 0) throw new KantiException(r, strerror(r));
            return r;
        } catch (KantiException ke) {
            throw ke;
        } catch (Throwable t) {
            throw new RuntimeException(t);
        }
    }
}
