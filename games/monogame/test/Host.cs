using System;
using System.Diagnostics;
using System.IO;
using System.Threading;
using KantiTiny;

class Host
{
    static void Main()
    {
        var expected = File.ReadAllLines("test/expected.txt");
        int index = 0;
        var voice = new KantiSpeaker((bytes,rate) => {
            uint checksum = 2166136261;
            foreach(byte v in bytes) checksum = unchecked((checksum ^ v) * 16777619);
            if (rate != 24000 || expected[index] != $"{index+1} {bytes.Length/2} {checksum}")
                throw new Exception($"PCM mismatch at {index+1}");
            ++index;
        });
        foreach (var line in File.ReadLines("test/sentences.txt"))
        {
            var start = Stopwatch.StartNew();
            int last = index;
            voice.Speak(line);
            while (index == last && start.ElapsedMilliseconds < 15000)
            {
                voice.Update();
                Thread.Sleep(1);
            }
            if (index == last) throw new Exception("Voice timeout");
        }
        if(index!=50) throw new Exception("Missing lines");
        Console.WriteLine("MonoGame speaker 50/50");
        using var guide = new Guide();
        guide.Greet();
        var clock = Stopwatch.StartNew();
        float peak = 0;
        while(clock.Elapsed.TotalSeconds<5)
        {
            guide.Update();
            peak=Math.Max(peak,guide.Mouth);
            Thread.Sleep(10);
        }
        if(peak<=0 || guide.Mouth!=0)throw new Exception("Mouth animation did not finish");
        Console.WriteLine($"MonoGame SoundEffect and mouth peak {peak}, final {guide.Mouth}");
    }
}
