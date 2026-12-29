using KantiTiny;
using System.Collections.Generic;
using System.Linq;
using System;
using System.IO;
using System.Threading.Tasks;
class MonoProof
{
    static async Task Main()
    {
        var expected = File.ReadAllLines("test/expected.txt");
        int i = 0;
        var path = Environment.GetEnvironmentVariable("KANTI_PCM_REFERENCE");
        byte[] reference = path == null ? null : File.ReadAllBytes(path);
        int offset = 0;
        foreach (var line in File.ReadAllLines("test/sentences.txt"))
        {
            var pcm = await Voice.Say(line);
            if(reference != null)
            {
                var streamed = new List<short>();
                await Voice.Stream(line,streamed.AddRange);
                if (!pcm.SequenceEqual(streamed)) throw new Exception("Stream mismatch");
                foreach(short sample in pcm)
                {
                    if ((byte)sample != reference[offset++] || (byte)(sample>>8) != reference[offset++])
                        throw new Exception("Reference sample mismatch");
                }
            }
            uint hash = 2166136261;
            foreach (short sample in pcm)
            {
                hash = (hash ^ (byte)sample) * 16777619;
                hash = (hash ^ (byte)(sample >> 8)) * 16777619;
            }
            if ($"{i+1} {pcm.Length} {hash}" != expected[i]) throw new Exception("Mismatch " + i);
            ++i;
        }
        if (i != 50) throw new Exception("Missing tests");
        if (reference != null && offset != reference.Length) throw new Exception("Wrong byte count");
        Console.WriteLine("Unity Mono P/Invoke 50/50" + (reference == null ? "" : ", say and stream byte equality"));
    }
}
