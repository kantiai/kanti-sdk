# Kanti for home servers

**Your home server can talk now.** One small container gives you a page to type and listen, and a speech address that Open WebUI and other apps can use. The whole English voice is 254 KB. No cloud, no API key, no model to download.

[![Give your home server a voice](https://raw.githubusercontent.com/kantiai/home-server-apps/main/assets/card.png)](https://kantiai.com/?utm_source=home-servers&utm_medium=listing)

[Type a sentence and hear it](https://kantiai.com/?utm_source=home-servers&utm_medium=listing) · [All toolkits](https://github.com/kantiai/kanti-sdk)

## Install

**Umbrel.** Open the **App Store**, press **⋮ > Community App Stores**, and add:

```
https://github.com/kantiai/home-server-apps
```

**CasaOS and ZimaOS.** Press **+ > Install a customized app > Import**, and paste [this file](casaos/docker-compose.yml).

**Unraid.** In a terminal on the server, then choose **kanti-tts** under **Docker > Add Container > Template**:

```sh
wget -P /boot/config/plugins/dockerMan/templates-user https://raw.githubusercontent.com/kantiai/home-server-apps/main/unraid/kanti-tts.xml
```

**Any machine with Docker:**

```sh
docker run -d --restart unless-stopped -p 8254:8080 ghcr.io/kantiai/kanti-tts
```

Then open `http://your-server:8254`.

![The page: a face that speaks, a text box and the address for other apps](https://raw.githubusercontent.com/kantiai/home-server-apps/main/assets/screenshot.png)

## Use the voice in other apps

In any app that takes an OpenAI speech address, enter:

| Setting | Value |
|---|---|
| API base URL | `http://your-server:8254/v1` |
| API key | any text |
| Model | `kanti-tiny` |
| Voice | `kanti-tiny` |

In Open WebUI this is under **Admin Panel > Settings > Audio**, with **OpenAI** as the text-to-speech engine.

The server has no password, so keep it on your own network.

## Licence

Apache-2.0. The source is in [kanti-sdk](https://github.com/kantiai/kanti-sdk/tree/main/languages/server).

Need a voice of your own for your product? [Kanti AI makes them](https://kantiai.com/for-products/?utm_source=home-servers&utm_medium=listing).
