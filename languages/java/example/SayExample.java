import com.kantiai.kanti.Kanti;
import java.nio.file.Paths;

public class SayExample {
    public static void main(String[] args) throws Exception {
        String text = args.length > 0 ? args[0] : "Your coffee is ready.";
        String out = args.length > 1 ? args[1] : "kanti.wav";
        Kanti.wavToFile(text, Paths.get(out));
        System.out.println("Wrote " + out + " (kanti " + Kanti.version() + ", " + Kanti.SAMPLE_RATE + " Hz)");
    }
}
