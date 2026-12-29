# Kanti Tiny for Minecraft Fabric

Put kanti-tts.jar in mods on the client. Use Fabric Loader 0.16.14 or later. Add -Dkanti.greeting=Welcome to the JVM arguments for a greeting at launch. Native libraries for Windows and Linux x64 and universal macOS are in the JAR. Client mods can speak on interaction.

```java
import io.kantiai.KantiMod;
class Guide {
    void talk(){ KantiMod.speak("Welcome home."); }
    float jaw(){ return KantiMod.mouth; }
}
```

Voice.say(text) returns a future of signed mono samples at 24000 Hz. Voice.stream(text, callback) delivers blocks on the worker. Optional seed defaults to 0x5EED1234. Blank input throws IllegalArgumentException. The player uses Java Sound on the default output.

Build with JDK 17 and `FABRIC_LOADER=/path/to/fabric-loader.jar bash native/java/build.sh` on macOS from the `games` folder.
