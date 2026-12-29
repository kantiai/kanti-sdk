import com.kantiai.kanti.Kanti;
import com.kantiai.kanti.KantiException;
import java.nio.file.Files;
import java.nio.file.Paths;
import java.util.List;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.atomic.AtomicInteger;

public class TestKantiJni {
    private static long fnv1aShorts(short[] pcm, long init) {
        long sum = init & 0xFFFFFFFFL;
        for (short s : pcm) {
            int v = s & 0xFFFF;
            sum = ((sum ^ (v & 0xFF)) * 16777619L) & 0xFFFFFFFFL;
            sum = ((sum ^ ((v >>> 8) & 0xFF)) * 16777619L) & 0xFFFFFFFFL;
        }
        return sum;
    }

    private static long fnv1aBytes(byte[] buf, int offset) {
        long sum = 2166136261L;
        for (int i = offset; i < buf.length; i++) {
            sum = ((sum ^ (buf[i] & 0xFF)) * 16777619L) & 0xFFFFFFFFL;
        }
        return sum;
    }

    public static void main(String[] args) throws Exception {
        String sentPath = args.length > 0 ? args[0] : "../test/sentences.txt";
        String expPath = args.length > 1 ? args[1] : "../test/expected.txt";

        if (Kanti.SAMPLE_RATE != 24000 || Kanti.DEFAULT_SEED != 0x5EED1234) {
            throw new AssertionError("metadata mismatch");
        }

        // Empty text check
        try {
            Kanti.say("   ");
            throw new AssertionError("expected KantiException for empty text");
        } catch (KantiException e) {
            if (e.getCode() != KantiException.ERR_EMPTY_TEXT) {
                throw new AssertionError("unexpected error code: " + e.getCode());
            }
        }

        // Early abort check
        AtomicInteger abortChunks = new AtomicInteger(0);
        try {
            Kanti.stream("Hello, welcome to Kanti.", chunk -> {
                abortChunks.incrementAndGet();
                return false;
            });
            throw new AssertionError("expected KantiException on abort");
        } catch (KantiException e) {
            if (e.getCode() != KantiException.ERR_ABORTED || abortChunks.get() != 1) {
                throw new AssertionError("unexpected abort state");
            }
        }

        List<String> sentences = Files.readAllLines(Paths.get(sentPath));
        List<String> expected = Files.readAllLines(Paths.get(expPath));
        if (sentences.size() != 50 || expected.size() != 50) {
            throw new AssertionError("expected 50 lines");
        }

        for (int i = 0; i < 50; i++) {
            String line = sentences.get(i);
            String[] parts = expected.get(i).trim().split("\\s+");
            int idx = Integer.parseInt(parts[0]);
            int expN = Integer.parseInt(parts[1]);
            long expH = Long.parseLong(parts[2]);

            short[] pcm = Kanti.say(line);
            if (pcm.length != expN || fnv1aShorts(pcm, 2166136261L) != expH) {
                throw new AssertionError("JNI say mismatch at line " + idx);
            }

            final long[] sh = { 2166136261L };
            int sn = Kanti.stream(line, chunk -> {
                sh[0] = fnv1aShorts(chunk, sh[0]);
                return true;
            });
            if (sn != expN || sh[0] != expH) {
                throw new AssertionError("JNI stream mismatch at line " + idx);
            }

            byte[] wav = Kanti.wav(line);
            if (wav.length != 44 + expN * 2 || fnv1aBytes(wav, 44) != expH) {
                throw new AssertionError("JNI wav mismatch at line " + idx);
            }
        }

        // Concurrent async synthesis
        CompletableFuture<short[]> f1 = Kanti.sayAsync(sentences.get(0));
        CompletableFuture<short[]> f2 = Kanti.sayAsync(sentences.get(1));
        long h1 = Long.parseLong(expected.get(0).trim().split("\\s+")[2]);
        long h2 = Long.parseLong(expected.get(1).trim().split("\\s+")[2]);
        if (fnv1aShorts(f1.get(), 2166136261L) != h1 || fnv1aShorts(f2.get(), 2166136261L) != h2) {
            throw new AssertionError("async mismatch");
        }

        System.out.println("kanti-java-jni: 50 of 50 sentences match sample for sample");
    }
}
