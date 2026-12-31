# Kanti for openHAB

**Your home gets a voice of its own.** "The washing machine is done." "The back door is still open." Said by openHAB itself, without a cloud account, an API key or a voice server. The whole English voice is 254 KB.

[![The washing machine is done, says a small orange face](https://raw.githubusercontent.com/kantiai/kanti-sdk/main/integrations/openhab/assets/card.png)](https://kantiai.com/?utm_source=openhab&utm_medium=listing)

[Type a sentence and hear it](https://kantiai.com/?utm_source=openhab&utm_medium=listing) · [All toolkits](https://github.com/kantiai/kanti-sdk)

## Install

You need openHAB 5.3 or newer.

1. Download the add-on into the `addons` folder of openHAB. On openHABian and Debian:

   ```sh
   sudo wget -P /usr/share/openhab/addons https://github.com/kantiai/kanti-sdk/releases/download/openhab-v1.0.0/com.kantiai.openhab.voice.kantitts-1.0.0.jar
   ```

   With Docker, use the folder you mounted at `/openhab/addons`.
2. Open **Settings > Voice** and choose **Kanti** as the default text-to-speech service and **Kanti Tiny** as the default voice. openHAB finds the add-on by itself, no restart needed.

## Speak

From a rule:

```java
rule "Washing machine"
when
    Item Washer_Power changed to 0
then
    say("The washing machine is done.")
end
```

From JavaScript:

```js
actions.Voice.say('The washing machine is done.')
```

To name the voice and the speaker yourself:

```js
actions.Voice.say('Dinner is ready.', 'kantitts:tiny', 'webaudio')
```

It works with every audio sink that plays WAV, such as the speakers of the server, the browser and most network speakers.

## Good to know

- English only.
- Runs on 64-bit Intel, AMD and ARM: Linux (with Raspberry Pi 3, 4 and 5 on a 64-bit system, and Alpine), macOS and Windows.
- The same sentence always sounds the same.

## Build

```sh
gh run download -R kantiai/kanti-sdk -n libkanti-jni -D natives
sh integrations/openhab/build.sh natives
```

The build speaks 50 reference sentences and compares every sample. `test/in_openhab.py http://localhost:8080` does the same through a running openHAB.

## License

Apache-2.0
