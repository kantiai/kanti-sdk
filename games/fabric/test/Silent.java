import java.lang.reflect.Proxy;
import javax.sound.sampled.*;
import javax.sound.sampled.spi.MixerProvider;

/** A sound card that nobody hears. It takes the samples at the speed of a real one.
 * The game has two class loaders, so the counts are system properties: silent.bytes and silent.closed. */
public final class Silent extends MixerProvider {
    static final Mixer.Info INFO = new Mixer.Info("Silent", "Kanti test", "takes samples, plays nothing", "1") {};

    static SourceDataLine line() {
        return (SourceDataLine) Proxy.newProxyInstance(Silent.class.getClassLoader(), new Class<?>[] {SourceDataLine.class}, (self, method, args) -> {
            switch (method.getName()) {
                case "write": int n = (Integer) args[2]; System.setProperty("silent.bytes", "" + (Long.getLong("silent.bytes", 0) + n)); Thread.sleep(n * 1000L / 48000); return n;
                case "close": System.setProperty("silent.closed", "true"); return null;
                case "open": System.setProperty("silent.closed", "false"); return null;
                default: return method.getReturnType() == boolean.class ? (Object) false : method.getReturnType() == int.class ? (Object) 0 : null;
            }
        });
    }
    @Override public Mixer.Info[] getMixerInfo() { return new Mixer.Info[] {INFO}; }
    @Override public Mixer getMixer(Mixer.Info info) {
        if (info != null && info != INFO) throw new IllegalArgumentException();
        return (Mixer) Proxy.newProxyInstance(Silent.class.getClassLoader(), new Class<?>[] {Mixer.class}, (self, method, args) -> {
            switch (method.getName()) {
                case "getLine": return line();
                case "isLineSupported": return SourceDataLine.class.isAssignableFrom(((Line.Info) args[0]).getLineClass());
                case "getMixerInfo": return INFO;
                case "getSourceLineInfo": return new Line.Info[] {new DataLine.Info(SourceDataLine.class, new AudioFormat(24000, 16, 1, true, false))};
                case "getTargetLineInfo": return new Line.Info[0];
                default: return method.getReturnType() == int.class ? (Object) 0 : method.getReturnType() == boolean.class ? (Object) false : null;
            }
        });
    }
}
