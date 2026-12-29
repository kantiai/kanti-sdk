#if KANTI_STANDALONE
using System;
using System.Threading.Tasks;

class RunFixture
{
    public static async Task Main()
    {
        var tests = new VoiceTests();
        int count = 0;
        foreach (int index in VoiceTests.Cases)
        {
            await tests.Reference(index);
            count++;
        }
        tests.Empty();
        await tests.Streamed();
        if(count != 50) throw new Exception("Missing reference lines");
        Console.WriteLine("Unity Mono direct NUnit fixture calls 52/52 (50 lines, empty, stream)");
    }
}
#endif
