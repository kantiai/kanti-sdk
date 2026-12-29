import com.kantiai.processing.KantiEmptyTextException;
import com.kantiai.processing.KantiTTS;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;

public class ProofTest {
    private static long fnv1a(short[] pcm) {
        long sum = 2166136261L;
        for (short s : pcm) {
            int v = s & 0xFFFF;
            sum = ((sum ^ (v & 0xFF)) * 16777619L) & 0xFFFFFFFFL;
            sum = ((sum ^ (v >>> 8)) * 16777619L) & 0xFFFFFFFFL;
        }
        return sum;
    }

    public static void main(String[] args) throws Exception {
        List<String> sentences = Files.readAllLines(Path.of(args[0]));
        List<String> expected = Files.readAllLines(Path.of(args[1]));
        KantiTTS kanti = new KantiTTS();
        try {
            boolean threw = false;
            try {
                kanti.say("   ");
            } catch (KantiEmptyTextException e) {
                threw = true;
            }
            if (!threw) throw new AssertionError("Expected KantiEmptyTextException");

            int idx = 0;
            for (int i = 0; i < sentences.size(); i++) {
                String line = sentences.get(i).trim();
                if (line.isEmpty()) continue;
                idx++;
                short[] pcm = kanti.say(line);
                String got = idx + " " + pcm.length + " " + fnv1a(pcm);
                String exp = expected.get(idx - 1).trim();
                if (!got.equals(exp)) {
                    throw new AssertionError("Mismatch on line " + idx + ": " + got + " != " + exp);
                }
            }
            if (idx != 50) throw new AssertionError("Expected 50 lines, got " + idx);
            byte[] wav = kanti.sayWav(sentences.get(12));
            if (wav.length <= 44 || wav[0] != 'R' || wav[1] != 'I') {
                throw new AssertionError("Invalid WAV");
            }
            System.out.println("PASS processing: 50 of 50 sentences match, sample for sample");
        } finally {
            kanti.dispose();
        }
    }
}
