# Kanti Text to Speech

## Set it up

1. Press **Install**, then **Start**.
2. Home Assistant finds the voice by itself. Open **Settings > Devices & services** and press **Add** on the Wyoming Protocol card for Kanti.
3. Open **Settings > Voice assistants**, choose your assistant, and select **kanti-tiny** under **Text-to-speech**.

## Speak from an automation

```yaml
action: tts.speak
target:
  entity_id: tts.kanti_tiny
data:
  media_player_entity_id: media_player.kitchen
  message: The washing machine is done.
```

Pick your own names in the action editor if they differ.

## Good to know

- English only, 24 kHz.
- There is nothing to configure and nothing to download after the install.
- The network port is closed by default, because Home Assistant reaches the app from the inside. Open port 10200 on the app's page only if another machine should use the voice.

## Help

Write to [the issue list](https://github.com/kantiai/home-assistant-apps/issues).
