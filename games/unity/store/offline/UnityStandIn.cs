// Small stand-ins for the Unity classes the package uses, so its own C# can compile and run without the editor.
// This is not Unity. It proves the logic and the voice, not drawing, import or real audio output.
using System;
using System.Collections.Generic;
using System.Linq;
namespace UnityEngine
{
    public class Object
    {
        internal bool dead; public string name = ""; public HideFlags hideFlags;
        public static implicit operator bool(Object o) => o is object && !o.dead;
        public static bool operator ==(Object a, Object b) => (a is null || a.dead) ? (b is null || b.dead) : ReferenceEquals(a, b);
        public static bool operator !=(Object a, Object b) => !(a == b);
        public override bool Equals(object o) => ReferenceEquals(this, o);
        public override int GetHashCode() => System.Runtime.CompilerServices.RuntimeHelpers.GetHashCode(this);
        public static void Destroy(Object o) { if (o is object) o.dead = true; }
    }
    [Flags] public enum HideFlags { None, HideAndDontSave = 61 }
    public class GameObject : Object
    {
        public readonly List<Component> parts = new List<Component>(); public Transform transform; public Transform parent;
        public GameObject(string n = "") { name = n; transform = AddComponent<Transform>(); }
        public T AddComponent<T>() where T : Component, new() { var c = new T { gameObject = this }; parts.Add(c); return c; }
        public T GetComponent<T>() => parts.OfType<T>().FirstOrDefault();
    }
    public class Component : Object
    {
        public GameObject gameObject; public Transform transform => gameObject.transform;
        public T GetComponent<T>() => gameObject.GetComponent<T>();
        public T GetComponentInParent<T>() where T : class { for (var g = gameObject; g is object; g = g.parent?.gameObject) { var c = g.GetComponent<T>(); if (c != null) return c; } return null; }
    }
    public class Behaviour : Component { public bool enabled = true; public bool isActiveAndEnabled => enabled && !dead; }
    public class MonoBehaviour : Behaviour { }
    public class Transform : Component { public Vector3 localScale = new Vector3(1, 1, 1), localPosition; public Quaternion localRotation = new Quaternion(0, 0, 0, 1); }
    public struct Vector3
    {
        public float x, y, z; public Vector3(float a, float b, float c) { x = a; y = b; z = c; }
        public static Vector3 LerpUnclamped(Vector3 a, Vector3 b, float t) => new Vector3(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t, a.z + (b.z - a.z) * t);
        public static Vector3 Scale(Vector3 a, Vector3 b) => new Vector3(a.x * b.x, a.y * b.y, a.z * b.z);
    }
    public struct Quaternion
    {
        public float x, y, z, w; public Quaternion(float a, float b, float c, float d) { x = a; y = b; z = c; w = d; }
        public static Quaternion Euler(float x, float y, float z) => new Quaternion(x, y, z, 1);
        public static Quaternion operator *(Quaternion a, Quaternion b) => new Quaternion(b.x, b.y, b.z, 1);
    }
    public static class Mathf
    {
        public static float Clamp01(float v) => Math.Min(1, Math.Max(0, v)); public static float Sqrt(float v) => (float)Math.Sqrt(v);
        public static float Sin(float v) => (float)Math.Sin(v); public static float Exp(float v) => (float)Math.Exp(v); public static float Abs(float v) => Math.Abs(v);
        public static float Min(float a, float b) => Math.Min(a, b); public static float Max(float a, float b) => Math.Max(a, b);
        public static float Lerp(float a, float b, float t) => a + (b - a) * Clamp01(t);
    }
    public static class Random { public static float Range(float a, float b) => (a + b) / 2; }
    public static class Time { public static float time, deltaTime = 1f / 60; }
    public static class Debug { public static int errors; public static void LogError(object m, Object c = null) { ++errors; Console.WriteLine("LogError " + m); } public static void LogException(Exception e, Object c = null) { ++errors; Console.WriteLine("LogException " + e.Message); } }
    public class AudioClip : Object
    {
        public float[] data; public int frequency; public float length => data.Length / (float)frequency;
        public static AudioClip Create(string n, int len, int ch, int hz, bool stream) => new AudioClip { name = n, data = new float[len], frequency = hz };
        public bool SetData(float[] d, int at) { d.CopyTo(data, at); return true; }
    }
    public class AudioSource : Behaviour
    {
        public AudioClip clip; public bool loop, isPlaying; public float pitch = 1; public int timeSamples;
        public void Play() { isPlaying = true; timeSamples = 0; } public void Stop() { isPlaying = false; timeSamples = 0; }
        public void Advance(float s) { if (!isPlaying) return; timeSamples += (int)(s * 24000 * pitch); if (timeSamples >= clip.data.Length) Stop(); }
    }
    public enum RuntimePlatform { OSXPlayer, WebGLPlayer } public static class Application { public static RuntimePlatform platform; }
    public static class Screen { public static int width = 1280, height = 720; }
    public struct Color { public float r, g, b, a; public Color(float r, float g, float b, float a = 1) { this.r = r; this.g = g; this.b = b; this.a = a; } public static Color white => new Color(1, 1, 1); }
    public struct Rect { public float x, y, width, height; public Rect(float a, float b, float c, float d) { x = a; y = b; width = c; height = d; } }
    public struct Vector2 { public float x, y; } public struct Matrix4x4 { public static Matrix4x4 Scale(Vector3 v) => default; }
    public enum TextureFormat { RGBA32 } public enum TextureWrapMode { Clamp } public enum TextAnchor { MiddleCenter, MiddleLeft } public enum TextClipping { Clip } public enum FontStyle { Normal, Bold }
    public class Texture2D : Object { public Texture2D(int w, int h, TextureFormat f, bool m) { } public TextureWrapMode wrapMode; public void SetPixel(int x, int y, Color c) { } public void Apply() { } }
    public class RectOffset { public RectOffset(int a, int b, int c, int d) { } }
    public class GUIStyleState { public Texture2D background; public Color textColor; }
    public class GUIContent { public string text; public GUIContent(string t) { text = t; } }
    public class GUIStyle
    {
        public int fontSize; public TextAnchor alignment; public TextClipping clipping; public FontStyle fontStyle; public bool wordWrap; public RectOffset border, padding;
        public GUIStyleState normal = new GUIStyleState(), focused = new GUIStyleState(), hover = new GUIStyleState(), active = new GUIStyleState();
        public Vector2 CalcSize(GUIContent c) => new Vector2 { x = c.text.Length * fontSize * .5f + 56, y = fontSize }; public float CalcHeight(GUIContent c, float w) => 64;
    }
    public enum EventType { KeyDown, Repaint, Used } public enum KeyCode { None, Return, KeypadEnter }
    public class Event { public static Event current = new Event(); public EventType type = EventType.Repaint; public KeyCode keyCode; public void Use() => type = EventType.Used; }
    public static class GUI
    {
        public static Matrix4x4 matrix; public static string press, typing; public static List<string> seen = new List<string>(); public static List<Rect> boxes = new List<Rect>();
        public static void Label(Rect r, string s, GUIStyle g) => seen.Add(s); public static void Label(Rect r, GUIContent s, GUIStyle g) => seen.Add(s.text);
        public static string TextField(Rect r, string s, int n, GUIStyle g) { boxes.Add(r); return typing ?? s; }
        public static bool Button(Rect r, string s, GUIStyle g) { boxes.Add(r); return s == press; }
        public static float HorizontalSlider(Rect r, float v, float a, float b) => v;
    }
    [AttributeUsage(AttributeTargets.All)] public class SerializeField : Attribute { }
    public class RequireComponent : Attribute { public RequireComponent(Type t) { } } public class AddComponentMenu : Attribute { public AddComponentMenu(string s) { } }
    public class TooltipAttribute : Attribute { public TooltipAttribute(string s) { } } public class MinAttribute : Attribute { public MinAttribute(float f) { } }
}
namespace UnityEngine.Events
{
    public delegate void UnityAction<T>(T value);
    public class UnityEvent<T> { event UnityAction<T> on; public void AddListener(UnityAction<T> a) => on += a; public void RemoveListener(UnityAction<T> a) => on -= a; public void Invoke(T v) => on?.Invoke(v); }
}
namespace AOT { public class MonoPInvokeCallbackAttribute : Attribute { public MonoPInvokeCallbackAttribute(Type t) { } } }
