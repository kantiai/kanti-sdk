# Kanti for Home Assistant

**Your home gets a voice, and it stays at home.** An English voice for Assist, timers and announcements in 254 KB. No cloud and no API key.

[![The washing machine is done, says a small orange face](https://raw.githubusercontent.com/kantiai/home-assistant-apps/main/assets/card.png)](https://kantiai.com/?utm_source=home-assistant&utm_medium=listing)

[Type a sentence and hear it](https://kantiai.com/?utm_source=home-assistant&utm_medium=listing) · [All toolkits](https://github.com/kantiai/kanti-sdk)

## Install

[![Add this repository to your Home Assistant](https://my.home-assistant.io/badges/supervisor_add_addon_repository.svg)](https://my.home-assistant.io/redirect/supervisor_add_addon_repository/?repository_url=https%3A%2F%2Fgithub.com%2Fkantiai%2Fhome-assistant-apps)

Press the button, or open **Settings > Apps > Install app > ⋮ > Repositories** and paste `https://github.com/kantiai/home-assistant-apps`. Then install **Kanti Text to Speech** and start it. Home Assistant finds the voice and offers to add it.

It runs on Home Assistant OS, on 64-bit Arm (Raspberry Pi 4 and 5, Home Assistant Green) and on Intel and AMD.

**No Home Assistant OS?** Run the same voice in Docker:

```sh
docker run -d --restart unless-stopped -p 10200:10200 ghcr.io/kantiai/kanti-tts-wyoming
```

Then add the **Wyoming Protocol** integration with that machine's address and port `10200`. Or skip the server and use the [HACS integration](https://github.com/kantiai/kanti-tts-homeassistant).

## Licence

Apache-2.0. The source of the voice and the server is in [kanti-sdk](https://github.com/kantiai/kanti-sdk/tree/main/languages/home-assistant).

Need a voice of your own for your product? [Kanti AI makes them](https://kantiai.com/for-products/?utm_source=home-assistant&utm_medium=listing).
