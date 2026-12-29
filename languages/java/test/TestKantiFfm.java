import com.kantiai.kanti.KantiException;
import com.kantiai.kanti.KantiFFM;
import java.nio.file.Files;
import java.nio.file.Paths;
import java.util.List;

public class TestKantiFfm {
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
        String libPath = args[0];
        String sentPath = args[1];
        String expPath = args[2];

        KantiFFM kanti = new KantiFFM(Paths.get(libPath));

        try {
            kanti.say("");
            throw new AssertionError("expected KantiException");
        } catch (KantiException e) {
            if (e.getCode() != KantiException.ERR_EMPTY_TEXT) throw new AssertionError("wrong error");
        }

        List<String> sentences = Files.readAllLines(Paths.get(sentPath));
        List<String> expected = Files.readAllLines(Paths.get(expPath));

        for (int i = 0; i < 50; i++) {
            String line = sentences.get(i);
            String[] parts = expected.get(i).trim().split("\\s+");
            int idx = Integer.parseInt(parts[0]);
            int expN = Integer.parseInt(parts[1]);
            long expH = Long.parseLong(parts[2]);

            short[] pcm = kanti.say(line);
            if (pcm.length != expN || fnv1aShorts(pcm, 2166136261L) != expH) {
                throw new AssertionError("FFM say mismatch at line " + idx);
            }

            final long[] sh = { 2166136261L };
            int sn = kanti.stream(line, chunk -> {
                sh[0] = fnv1aShorts(chunk, sh[0]);
                return true;
            });
            if (sn != expN || sh[0] != expH) {
                throw new AssertionError("FFM stream mismatch at line " + idx);
            }

            byte[] wav = kanti.wav(line);
            if (wav.length != 44 + expN * 2 || fnv1aBytes(wav, 44) != expH) {
                throw new AssertionError("FFM wav mismatch at line " + idx);
            }
        }

        System.out.println("kanti-java-ffm: 50 of 50 sentences match sample for sample (libkanti " + kanti.version() + ")");
    }
}
