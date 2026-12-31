import com.badlogic.gdx.ApplicationAdapter;
import com.badlogic.gdx.Gdx;
import com.badlogic.gdx.Version;
import com.badlogic.gdx.backends.headless.HeadlessApplication;
import com.badlogic.gdx.backends.headless.HeadlessApplicationConfiguration;
import com.badlogic.gdx.backends.lwjgl3.audio.OpenALLwjgl3Audio;
import com.badlogic.gdx.backends.lwjgl3.audio.OpenALSound;
import com.badlogic.gdx.files.FileHandle;
import com.kantiai.gdx.KantiVoice;

import java.nio.file.Files;
import java.nio.file.Paths;
import java.util.List;

/** The real libGDX without a window, with its real OpenAL sound and OpenAL's silent output (ALSOFT_DRIVERS=null). */
public class Check extends ApplicationAdapter {
    static volatile Throwable error;
    static volatile boolean passed;
    static byte[] played;

    /** Remembers the bytes and hands them to libGDX's own sound system. */
    static class Audio extends OpenALLwjgl3Audio {
        Audio() {
            super(16, 9, 512);
        }

        @Override
        public OpenALSound newSound(FileHandle file) {
            played = file.readBytes();
            return super.newSound(file);
        }
    }

    final KantiVoice voice = new KantiVoice();
    final List<String> lines, rows;
    int index = -1, ended;
    float peak;
    String step = "lines";
    final long start = System.nanoTime();

    Check() throws Exception {
        lines = Files.readAllLines(Paths.get(System.getProperty("data"), "sentences.txt"));
        rows = Files.readAllLines(Paths.get(System.getProperty("data"), "expected.txt"));
    }

    static void require(boolean ok, String what) {
        if (!ok) throw new AssertionError(what);
    }

    @Override
    public void create() {
        Gdx.audio = new Audio();
        voice.setOnEnd(() -> ended++);
        for (String bad : new String[] {"", "  ", null, "a\0b"}) {
            try {
                voice.speak(bad);
            } catch (IllegalArgumentException expected) {
                continue;
            }
            require(false, "blank text spoke");
        }
    }

    @Override
    public void render() {
        try {
            step();
            require(System.nanoTime() - start < 60e9, "timeout in " + step + " " + index);
        } catch (Throwable e) {
            error = e;
            Gdx.app.exit();
        }
    }

    void step() {
        float level = voice.update();
        if (step.equals("lines") && (index < 0 || played != null)) {
            if (played != null) {
                int h = 0x811c9dc5;
                for (int i = 44; i < played.length; i++) h = (h ^ played[i] & 255) * 16777619;
                String row = index + 1 + " " + (played.length - 44) / 2 + " " + Integer.toUnsignedString(h);
                require(row.equals(rows.get(index)), row);
                played = null;
            }
            if (++index < lines.size()) {
                voice.speak(lines.get(index));
            } else {
                require(index == 50, "50 lines");
                voice.speak("Welcome home.");
                step = "play";
            }
        } else if (step.equals("play")) {
            peak = Math.max(peak, level);
            if (!voice.isSpeaking()) {
                require(ended == 1 && peak > 0.3 && level == 0, "end " + ended + " " + peak);
                voice.speak("This line is cut short.");
                step = "stop";
            }
        } else if (step.equals("stop") && level > 0) {
            voice.setVolume(0.5f);
            voice.setPan(-1);
            voice.stop();
            require(!voice.isSpeaking() && voice.update() == 0 && ended == 1, "stop");
            passed = true;
            Gdx.app.exit();
        }
    }

    public static void main(String[] args) throws Exception {
        HeadlessApplicationConfiguration config = new HeadlessApplicationConfiguration();
        config.updatesPerSecond = 200;
        Check check = new Check();
        new HeadlessApplication(check, config);
        while (!passed && error == null) Thread.sleep(20);
        if (error != null) {
            error.printStackTrace();
            System.exit(1);
        }
        System.out.printf("libGDX %s with OpenAL, Java %s: 50/50, a line to its end, mouth peak %.2f, stop, blank text%n",
            Version.VERSION, System.getProperty("java.version"), check.peak);
        System.exit(0);
    }
}
