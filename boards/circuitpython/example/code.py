import time
import board
import audiobusio
import audiocore

audio = audiobusio.I2SOut(board.GP10, board.GP11, board.GP9)
with open("hello.wav", "rb") as file:
    wave = audiocore.WaveFile(file)
    audio.play(wave)
    while audio.playing:
        time.sleep(0.01)
