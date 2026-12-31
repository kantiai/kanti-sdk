# Kanti Tiny for ESPHome

Run `engine/package.sh esphome`. Keep components and src together in dist/esphome.
Use an S3 DevKit with octal PSRAM. In example/secrets.yaml set wifi_ssid and wifi_password.
Build with `esphome compile example/voice.yaml` in the assembled folder.
Add the device to Home Assistant. Open Developer Tools > Actions and run

```yaml
action: esphome.kanti_speak
data:
  message: >-
    The front door
    is open.
```

A worker renders the full line in PSRAM and plays it through I2S. The queue holds two pending lines.
In a lambda use `id(voice).speak(text, seed)`. The default seed is 0x5EED1234.
The source audio is 24 kHz. The amplifier receives duplicate samples at 48 kHz.

| S3 | MAX98357A |
|---|---|
| GPIO4 | BCLK |
| GPIO5 | LRC |
| GPIO6 | DIN |
| 5V, GND | VIN, GND |
| Speaker + and - | OUT+ and OUT- |
