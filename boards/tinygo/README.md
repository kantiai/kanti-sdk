# Request speech from TinyGo

Use a separate ESP32-C3 running HelloSerial. Connect it to a Pico 2 over hardware UART.
Select UART0 for Serial on C3 with USB CDC on boot disabled. The Pico requests a fixed
sentence with one byte. The example drains the 79,104 PCM bytes and prints the count.

```go
uart := machine.UART0
uart.Configure(machine.UARTConfig{BaudRate: 921600, TX: machine.GP0, RX: machine.GP1})
uart.WriteByte(1)
for uart.Buffered() == 0 {}
first, err := uart.ReadByte()
```

| Pico 2 | ESP32-C3 Dev Module |
|---|---|
| GP0 TX | GPIO20 RX |
| GP1 RX | GPIO21 TX |
| GND | GND |
| USB | Separate USB power for each board |

Build from this directory with `tinygo build -target=pico2 -o hello.uf2 example/main.go`.
Start the Pico after the C3 boots. Use the native C library to synthesize arbitrary text.
