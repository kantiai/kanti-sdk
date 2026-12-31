import io.kantiai.KantiMod;
import io.kantiai.Voice;
import java.nio.file.*;
import java.util.List;
import java.util.concurrent.TimeUnit;
import net.fabricmc.api.ClientModInitializer;
import net.fabricmc.loader.api.FabricLoader;

/** A second mod in the real client. It starts where every client mod starts, checks the voice and stops the game before its window opens. */
public final class Check implements ClientModInitializer {
    static void require(boolean ok, String what) { if (!ok) throw new AssertionError(what); }

    static long bytes() { return Long.getLong("silent.bytes", 0); }

    @Override public void onInitializeClient() {
        int code = 1;
        try {
            FabricLoader loader = FabricLoader.getInstance();
            Path data = Paths.get(System.getProperty("kanti.data"));
            List<String> lines = Files.readAllLines(data.resolve("sentences.txt")), rows = Files.readAllLines(data.resolve("expected.txt"));
            for (int i = 0; i < 50; i++) {
                short[] pcm = Voice.say(lines.get(i)).get(60, TimeUnit.SECONDS);
                int h = 0x811c9dc5;
                for (short s : pcm) { h = (h ^ s & 255) * 16777619; h = (h ^ s >> 8 & 255) * 16777619; }
                require(rows.get(i).equals((i + 1) + " " + pcm.length + " " + Integer.toUnsignedString(h)), lines.get(i));
            }
            for (int i = 0; i < 100 && !Boolean.getBoolean("silent.closed"); i++) Thread.sleep(100);
            require(Boolean.getBoolean("silent.closed") && bytes() > 24000, "the greeting was not played to its end");
            float[] peak = {0}; long before = bytes(), start = System.nanoTime();
            KantiMod.speak("The ferry leaves at six.", Voice.SEED, v -> peak[0] = Math.max(peak[0], v)).get(30, TimeUnit.SECONDS);
            double seconds = (System.nanoTime() - start) / 1e9, length = (bytes() - before) / 48000.0;
            require(length > 1 && seconds >= length * 0.8 && peak[0] > 0.5, "line " + length + " in " + seconds);
            boolean refused = false;
            try { KantiMod.speak("  "); } catch (IllegalArgumentException e) { refused = true; }
            require(refused, "blank text spoke");
            System.out.printf("Minecraft %s, Fabric Loader %s, Java %s: 50/50, greeting, a line of %.2f s in %.2f s, mouth peak %.2f, blank text%n",
                loader.getModContainer("minecraft").get().getMetadata().getVersion(), loader.getModContainer("fabricloader").get().getMetadata().getVersion(),
                System.getProperty("java.version"), length, seconds, peak[0]);
            code = 0;
        } catch (Throwable e) { e.printStackTrace(); }
        System.out.flush(); System.err.flush();
        Runtime.getRuntime().halt(code);
    }
}
