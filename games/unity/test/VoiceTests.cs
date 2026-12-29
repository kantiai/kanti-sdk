using System;
using System.IO;
using System.Linq;
using System.Collections.Generic;
using System.Threading.Tasks;
using NUnit.Framework;
using KantiTiny;
using UnityEngine;

public class VoiceTests
{
    public static IEnumerable<int> Cases => Enumerable.Range(1, 50);
    [TestCaseSource(nameof(Cases))]
    public async Task Reference(int index)
    {
#if KANTI_STANDALONE
        string file = Path.GetFullPath("test");
#else
        string file = Path.Combine(Application.dataPath, "Tests/");
#endif
        string line = File.ReadAllLines(Path.Combine(file,"sentences.txt"))[index-1];
        short[] a = await Voice.Say(line);
        uint hash = 2166136261;
        unchecked
        {
            foreach (short v in a)
            {
                hash = (hash ^ (byte)v) * 16777619;
                hash = (hash ^ (byte)(v >> 8)) * 16777619;
            }
        }
        Assert.AreEqual(File.ReadAllLines(Path.Combine(file,"expected.txt"))[index-1], $"{index} {a.Length} {hash}");
    }
    [Test] public void Empty() => Assert.Throws<ArgumentException>(() => { Voice.Stream(" ", x => {}); });
    [Test] public async Task Streamed()
    {
        var list = new List<short>();
        await Voice.Stream("Welcome.", list.AddRange, 13);
        CollectionAssert.AreEqual(await Voice.Say("Welcome.", 13), list);
    }
    [Test] public void Speaker()
    {
        var npc = new GameObject();
        try { npc.AddComponent<KantiSay>(); Assert.IsNotNull(npc.GetComponent<AudioSource>()); }
        finally { UnityEngine.Object.DestroyImmediate(npc); }
    }
}
