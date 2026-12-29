import com.badlogic.gdx.Gdx;
import com.badlogic.gdx.audio.AudioDevice;
import io.kantiai.*;
public final class Guide {
    public volatile float mouth;
    private final AudioDevice audio = Gdx.audio.newAudioDevice(Voice.sampleRate,true);
    private final KantiGdx voice = new KantiGdx(audio::writeSamples, v->mouth=v);
    public void greet(){voice.speak("Welcome back, captain.");}
    public void dispose(){audio.dispose();}
}
