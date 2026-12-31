// The real MonoGame sound system without a window: 50 lines, one line to its end, stop, blank text.
using Kanti.MonoGame;
using Kanti.Tts;
using Microsoft.Xna.Framework;
using Microsoft.Xna.Framework.Audio;

var root = args[0];
var expected = File.ReadAllLines(Path.Combine(root, "expected.txt"));
var sentences = File.ReadAllLines(Path.Combine(root, "sentences.txt"));
var same = 0;
for (var i = 0; i < 50; i++)
{
    var hash = 2166136261u;
    var line = KantiEngine.Say(sentences[i]);
    foreach (var s in line) { hash = (hash ^ (byte)s) * 16777619; hash = (hash ^ (byte)(s >> 8)) * 16777619; }
    var row = $"{i + 1} {line.Length} {hash}";
    if (row != expected[i]) throw new Exception($"Got {row}, want {expected[i]}");
    same++;
}

using var voice = new KantiVoice { Volume = 0 };
var ended = 0;
var peak = 0f;
voice.Ended += (_, _) => ended++;

void Until(Func<bool> done)
{
    var limit = Environment.TickCount64 + 15000;
    while (!done())
    {
        if (Environment.TickCount64 > limit) throw new Exception("Timeout");
        FrameworkDispatcher.Update();
        voice.Update();
        peak = Math.Max(peak, voice.Loudness);
        Thread.Sleep(5);
    }
}

voice.Speak("Welcome home.");
var length = KantiEngine.Say("Welcome home.").Length / 24000.0;
Until(() => voice.Loudness > 0);
var start = Environment.TickCount64;
Until(() => !voice.IsSpeaking);
var took = (Environment.TickCount64 - start) / 1000.0;
if (ended != 1 || peak < 0.3 || voice.Loudness != 0 || Math.Abs(took - length) > 0.3) throw new Exception($"End: {ended} {peak} {took} {length}");

voice.Speak("This line is cut short.");
Until(() => voice.Loudness > 0);
voice.Stop();
if (voice.IsSpeaking || voice.Loudness != 0 || ended != 1) throw new Exception("Stop");

foreach (var blank in new[] { "", "  ", "a\0b", null })
    try { voice.Speak(blank!); throw new Exception("Blank text was accepted"); } catch (ArgumentException) { }

Console.WriteLine($"MonoGame {typeof(SoundEffect).Assembly.GetName().Version} on .NET {Environment.Version}: {same}/50, a line of {length:0.00} s to its end in {took:0.00} s, mouth peak {peak:0.00}, stop, blank text");
