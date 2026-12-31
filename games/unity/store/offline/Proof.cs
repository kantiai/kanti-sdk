// Runs the package's own C# with the Mac library: the 50 test sentences, then the demo logic with stand-ins for Unity.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Threading;
using System.Threading.Tasks;
using KantiTiny;
using KantiTiny.Demo;
using UnityEngine;
static class Proof
{
    static int checks;
    static void Check(bool ok, string what) { if (!ok) throw new Exception("FAILED: " + what); ++checks; Console.WriteLine("ok  " + what); }
    static void Call(object o, string name) => o.GetType().GetMethod(name, BindingFlags.Instance | BindingFlags.NonPublic | BindingFlags.Public).Invoke(o, null);
    static void Set(object o, string field, object v) => o.GetType().GetField(field, BindingFlags.Instance | BindingFlags.NonPublic).SetValue(o, v);
    static async Task Wait(Func<bool> done) { for (int i = 0; i < 500 && !done(); ++i) await Task.Delay(10); }
    static async Task Main(string[] a)
    {
        string library = a[0], tests = a[1];
        NativeLibrary.SetDllImportResolver(typeof(Voice).Assembly, (n, asm, p) => n == "kanti" ? NativeLibrary.Load(library) : IntPtr.Zero);
        var lines = File.ReadAllLines(Path.Combine(tests, "sentences.txt")); var expected = File.ReadAllLines(Path.Combine(tests, "expected.txt"));
        int same = 0;
        for (int i = 0; i < lines.Length; ++i)
        {
            uint hash = 2166136261; var pcm = await Voice.Say(lines[i]);
            foreach (short s in pcm) { hash = (hash ^ (byte)s) * 16777619; hash = (hash ^ (byte)(s >> 8)) * 16777619; }
            if ($"{i + 1} {pcm.Length} {hash}" == expected[i]) ++same;
        }
        Check(same == 50 && lines.Length == 50, $"voice {same} of {lines.Length} sentences, sample for sample");

        var pip = new GameObject("Pip"); var speaker = pip.AddComponent<AudioSource>(); var voice = pip.AddComponent<KantiSay>();
        var mouthObject = new GameObject("Mouth") { parent = pip.transform }; mouthObject.transform.localScale = new Vector3(.46f, .07f, .2f);
        var mouth = mouthObject.AddComponent<KantiMouth>(); Set(mouth, "openScale", new Vector3(.62f, .52f, .2f));
        Call(mouth, "Awake"); Call(mouth, "OnEnable");
        var body = new GameObject("Body").transform; var arm1 = new GameObject().transform; var arm2 = new GameObject().transform; var eye = new GameObject().transform;
        var moves = pip.AddComponent<TalkingCharacter>();
        foreach (var (f, v) in new (string, object)[] { ("voice", voice), ("body", body), ("leftArm", arm1), ("rightArm", arm2), ("eyes", new[] { eye }) }) Set(moves, f, v);
        Call(moves, "Awake"); Call(moves, "OnEnable");
        var demo = new GameObject("Controls").AddComponent<DemoControls>(); Set(demo, "voice", voice); Call(demo, "Awake");

        float widest = 0, blink = 1;
        void Frame()
        {
            speaker.Advance(Time.deltaTime); Time.time += Time.deltaTime; Call(voice, "Update"); Call(mouth, "Update"); Call(moves, "Update");
            widest = Math.Max(widest, mouthObject.transform.localScale.y); blink = Math.Min(blink, eye.localScale.y);
        }
        void Finish(string line) { widest = 0; for (int i = 0; i < 2000 && voice.IsSpeaking; ++i) Frame(); for (int i = 0; i < 60; ++i) Frame(); Check(widest > .25f && mouthObject.transform.localScale.y < .075f && speaker.clip == null, $"mouth opens to {widest:0.00} and closes: {line}"); }

        Call(demo, "Start"); await Wait(() => demo.Status != ""); Check(voice.IsSpeaking && demo.Status.Contains("ready in"), "greets at start: " + demo.Status); Finish("start");
        Check(blink < .2f, "blinks");
        foreach (var line in new[] { "Welcome back, captain.", "The bridge is out. Take the ferry at 7:30.", "You found 3 gold keys!", "Who goes there?" })
        {
            GUI.press = line; GUI.seen.Clear(); Call(demo, "OnGUI"); GUI.press = null; await Wait(() => demo.Status != ""); Call(demo, "OnGUI");
            Check(GUI.seen.Contains(line), "bubble shows the line"); Finish(line);
        }
        GUI.typing = "Hello from the text box."; Event.current = new Event { type = EventType.KeyDown, keyCode = KeyCode.Return }; Call(demo, "OnGUI"); Event.current = new Event();
        await Wait(() => demo.Status != ""); Check(voice.IsSpeaking, "Enter speaks the typed line"); Finish("typed");
        GUI.typing = "   "; GUI.press = "Speak"; Call(demo, "OnGUI"); await Task.Delay(100); Check(!voice.IsSpeaking, "blank line does nothing");
        GUI.typing = "..."; Call(demo, "OnGUI"); await Task.Delay(300); Check(Debug.errors == 0, "a line with nothing to say gives a message, not an error: '" + demo.Status + "'"); GUI.press = GUI.typing = null; voice.Stop();
        demo.Speak("This first line is long and must never be heard at all."); demo.Speak("Second."); await Wait(() => demo.Status != ""); await Task.Delay(300);
        Check(speaker.clip.length < 2, "a new line replaces the one before it"); voice.Stop(); Check(!voice.IsSpeaking && speaker.clip == null, "Stop");
        voice.Play("Stopped before it starts."); voice.Stop(); await Task.Delay(400); Check(!voice.IsSpeaking, "Stop also drops a line that is still being made");
        voice.Play(" "); await Task.Delay(50); Check(Debug.errors == 1, "Play reports an empty line in the Console");
        foreach (var (w, h) in new[] { (1280, 720), (1920, 1080), (720, 1560), (1024, 768), (2400, 1080) })
        {
            Screen.width = w; Screen.height = h; GUI.boxes.Clear(); Call(demo, "OnGUI"); bool tall = h > w; float s = Math.Min(w / (tall ? 720f : 1280f), h / (tall ? 1100f : 720f));
            bool inside = GUI.boxes.All(r => r.x >= 0 && r.y >= 0 && (r.x + r.width) * s <= w + 1 && (r.y + r.height) * s <= h + 1);
            bool apart = !GUI.boxes.Where((r, i) => GUI.boxes.Skip(i + 1).Any(q => r.x < q.x + q.width && q.x < r.x + r.width && r.y < q.y + q.height && q.y < r.y + r.height)).Any();
            Check(inside && apart && GUI.boxes.Count == 6, $"controls fit {w} x {h}");
        }
        var clock = System.Diagnostics.Stopwatch.StartNew(); var three = await Voice.Say("The bridge is out. Take the ferry at 7:30."); Console.WriteLine($"speed  {three.Length / 24000.0:0.00} s of speech made in {clock.Elapsed.TotalSeconds:0.000} s on this Mac");
        Console.WriteLine($"{checks} checks passed");
    }
}
