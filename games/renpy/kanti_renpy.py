from kanti_voice import say, stream, sample_rate, SEED, TextError, Speaker

class KantiSay(Speaker):
    def __init__(self, play_audio, loudness=lambda v: None):
        super().__init__(play_audio, loudness)
