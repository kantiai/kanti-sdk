using System.Collections;
using System.IO;
using System.Linq;
using KantiTiny;
using KantiTiny.Demo;
using NUnit.Framework;
using UnityEngine;
using UnityEngine.SceneManagement;
using UnityEngine.TestTools;

/// <summary>Play Mode checks in the real editor: the demo speaks, the mouth moves, and pictures for the store page are saved.</summary>
public class StoreTests
{
    static string Folder => System.Environment.GetEnvironmentVariable("KANTI_SHOTS") ?? "Shots";

    static IEnumerator LoadDemo()
    {
        SceneManager.LoadScene("KantiTinyDemo");
        yield return null;
        yield return null;
    }

    static IEnumerator WaitFor(System.Func<bool> done, float seconds)
    {
        float end = Time.realtimeSinceStartup + seconds;
        while (!done() && Time.realtimeSinceStartup < end) yield return null;
    }

    [UnityTest] public IEnumerator DemoSpeaksEveryReadyLine()
    {
        yield return LoadDemo();
        var demo = Object.FindFirstObjectByType<DemoControls>();
        var voice = Object.FindFirstObjectByType<KantiSay>();
        var mouth = Object.FindFirstObjectByType<KantiMouth>().transform;
        float closed = mouth.localScale.y;
        foreach (string line in new[] { "Welcome back, captain.", "The bridge is out. Take the ferry at 7:30.", "You found 3 gold keys!", "Who goes there?" })
        {
            demo.Speak(line);
            yield return WaitFor(() => voice.IsSpeaking, 10);
            Assert.IsTrue(voice.IsSpeaking, line);
            float widest = 0;
            for (float t = 0; voice.IsSpeaking && t < 10; t += Time.unscaledDeltaTime) { widest = Mathf.Max(widest, mouth.localScale.y); yield return null; }
            Assert.Greater(widest, closed * 3, line);
            yield return new WaitForSeconds(0.6f);
            Assert.Less(mouth.localScale.y, closed * 1.3f, line);
        }
        LogAssert.NoUnexpectedReceived();
    }

    [UnityTest] public IEnumerator PausingTheGameKeepsTheLine()
    {
        yield return LoadDemo();
        var voice = Object.FindFirstObjectByType<KantiSay>();
        var speaker = voice.GetComponent<AudioSource>();
        yield return WaitFor(() => voice.IsSpeaking, 10);
        yield return new WaitForSeconds(0.3f);
        AudioListener.pause = true;
        yield return new WaitForSecondsRealtime(0.5f);
        AudioListener.pause = false;
        yield return null;
        Assert.IsTrue(speaker.clip, "The line was dropped by a pause.");
    }

    [UnityTest] public IEnumerator SavesPictures()
    {
        if (SystemInfo.graphicsDeviceType == UnityEngine.Rendering.GraphicsDeviceType.Null) Assert.Ignore("No graphics device");
        Directory.CreateDirectory(Folder);
        yield return LoadDemo();
        var demo = Object.FindFirstObjectByType<DemoControls>();
        var voice = Object.FindFirstObjectByType<KantiSay>();
        var mouth = Object.FindFirstObjectByType<KantiMouth>().transform;
        string[] lines = { "Welcome back, captain.", "The bridge is out. Take the ferry at 7:30.", "You found 3 gold keys!", "Who goes there?", "Any line you type." };
        for (int i = 0; i < lines.Length; ++i)
        {
            demo.Speak(lines[i]);
            yield return WaitFor(() => voice.IsSpeaking && mouth.localScale.y > 0.3f, 10);
            yield return new WaitForEndOfFrame();
            var picture = ScreenCapture.CaptureScreenshotAsTexture(2);
            File.WriteAllBytes(Path.Combine(Folder, $"demo-{i + 1}.png"), picture.EncodeToPNG());
            Object.Destroy(picture);
            yield return WaitFor(() => !voice.IsSpeaking, 10);
        }
        Assert.AreEqual(lines.Length, Directory.GetFiles(Folder, "demo-*.png").Length);
    }
}
