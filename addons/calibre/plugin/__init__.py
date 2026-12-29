"""Calibre InterfaceActionBase plugin descriptor for Kanti Tiny."""
try:
    from calibre.customize import InterfaceActionBase
except ImportError:
    class InterfaceActionBase:
        pass


class KantiCalibrePlugin(InterfaceActionBase):
    name = "Kanti Tiny Audiobook"
    description = "English text to speech in 254 KB, engine included. Export ebook chapters to offline 24 kHz WAV audiobook tracks."
    supported_platforms = ["windows", "osx", "linux"]
    author = "Kanti AI"
    version = (1, 0, 0)
    minimum_calibre_version = (6, 0, 0)
    actual_plugin = "calibre_plugins.kanti_tts.ui:KantiAction"

    def is_customizable(self):
        return False
