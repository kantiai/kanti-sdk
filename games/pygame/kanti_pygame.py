from kanti_voice import say, stream, sample_rate, SEED, TextError, Speaker
import io

class KantiSay(Speaker):
    def __init__(self, loudness=lambda v: None):
        self.channel = None
        super().__init__(self._start, loudness)

    def _start(self, wav):
        import pygame
        if self.channel:
            self.channel.stop()
        self.channel = pygame.mixer.Sound(file=io.BytesIO(wav)).play()
        if self.channel is None:
            raise RuntimeError("No free pygame mixer channel.")
