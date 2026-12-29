package main

import (
    "machine"
    "time"
)

func main() {
    uart := machine.UART0
    if err := uart.Configure(machine.UARTConfig{BaudRate: 921600, TX: machine.GP0, RX: machine.GP1}); err != nil {
        panic(err)
    }
    if err := uart.WriteByte(1); err != nil { panic(err) }
    deadline := time.Now().Add(60 * time.Second)
    count := 0
    for count < 79104 && time.Now().Before(deadline) {
        if uart.Buffered() > 0 {
            if _, err := uart.ReadByte(); err == nil { count++ }
        }
    }
    println(count)
}
