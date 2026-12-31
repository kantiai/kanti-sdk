using System;
using System.Collections.Generic;
using System.Diagnostics;
using UnityEngine;

namespace KantiTiny.Demo
{
    /// <summary>
    /// The text box, ready lines and speech bubble of the demo.
    /// It uses OnGUI, so the scene works with either input system and needs no UI package.
    /// </summary>
    public sealed class DemoControls : MonoBehaviour
    {
        const int MaxLetters = 160;

        [SerializeField] KantiSay voice;
        [SerializeField] string typed = "Type a line and I will say it.";
        [SerializeField] string[] readyLines =
        {
            "Welcome back, captain.",
            "The bridge is out. Take the ferry at 7:30.",
            "You found 3 gold keys!",
            "Who goes there?"
        };

        readonly List<UnityEngine.Object> owned = new List<UnityEngine.Object>();
        AudioSource speaker;
        GUIStyle bubble, field, chip, button, note;
        string bubbleText = "";
        string status = "";
        int request;

        public string Status => status;

        void Awake() => speaker = voice.GetComponent<AudioSource>();

        void Start()
        {
            // Browsers allow sound only after a click.
            if (Application.platform != RuntimePlatform.WebGLPlayer) Speak(readyLines[0]);
        }

        public async void Speak(string line)
        {
            if (string.IsNullOrWhiteSpace(line)) return;
            int ticket = ++request;
            bubbleText = line;
            status = "";
            var clock = Stopwatch.StartNew();
            try
            {
                await voice.Speak(line);
                if (!this || ticket != request || !speaker.clip) return;
                status = $"{speaker.clip.length:0.0} s of speech, ready in {clock.Elapsed.TotalSeconds:0.00} s";
            }
            catch (InvalidOperationException e)
            {
                if (this && ticket == request) status = e.Message;
            }
        }

        void OnGUI()
        {
            if (bubble == null) MakeStyles();
            bool tall = Screen.height > Screen.width;
            float width = tall ? 720 : 1280;
            float scale = Mathf.Min(Screen.width / width, Screen.height / (tall ? 1100f : 720f));
            GUI.matrix = Matrix4x4.Scale(new Vector3(scale, scale, 1));
            float w = Screen.width / scale, h = Screen.height / scale;

            if (bubbleText.Length > 0)
            {
                var words = new GUIContent(bubbleText);
                float wide = Mathf.Min(bubble.CalcSize(new GUIContent(bubbleText.Replace('\n', ' '))).x + 2, Mathf.Min(620, w - 40));
                GUI.Label(new Rect((w - wide) / 2, 28, wide, bubble.CalcHeight(words, wide)), words, bubble);
            }

            float panel = Mathf.Min(w - 40, 900), left = (w - panel) / 2, bottom = h - 24;
            GUI.Label(new Rect(left, bottom - 22, panel, 24), status, note);
            var pitchArea = new Rect(left + panel - 190, bottom - 22, 190, 24);
            GUI.Label(new Rect(pitchArea.x - 64, pitchArea.y, 58, 24), "Pitch", note);
            speaker.pitch = GUI.HorizontalSlider(new Rect(pitchArea.x, pitchArea.y + 6, 190, 18), speaker.pitch, 0.7f, 1.5f);

            var e = Event.current;
            bool enter = e.type == EventType.KeyDown && (e.keyCode == KeyCode.Return || e.keyCode == KeyCode.KeypadEnter);
            if (enter) e.Use();
            typed = GUI.TextField(new Rect(left, bottom - 92, panel - 150, 56), typed, MaxLetters, field);
            if (GUI.Button(new Rect(left + panel - 138, bottom - 92, 138, 56), "Speak", button) || enter) Speak(typed);

            int columns = tall ? 1 : 2;
            float cell = (panel - 12 * (columns - 1)) / columns;
            int rows = (readyLines.Length + columns - 1) / columns;
            for (int i = 0; i < readyLines.Length; ++i)
            {
                var place = new Rect(left + i % columns * (cell + 12), bottom - 104 - (rows - i / columns) * 52, cell, 44);
                if (GUI.Button(place, readyLines[i], chip)) Speak(readyLines[i]);
            }
        }

        void MakeStyles()
        {
            Color ink = new Color(0.07f, 0.1f, 0.17f), green = new Color(0.2f, 0.83f, 0.6f);
            bubble = Style(Color.white, Color.white, ink, 28, TextAnchor.MiddleCenter);
            bubble.wordWrap = true;
            bubble.padding = new RectOffset(28, 28, 18, 18);
            field = Style(Color.white, Color.white, ink, 22, TextAnchor.MiddleLeft);
            chip = Style(new Color(0.16f, 0.24f, 0.4f), new Color(0.22f, 0.32f, 0.52f), Color.white, 19, TextAnchor.MiddleCenter);
            button = Style(green, new Color(0.43f, 0.91f, 0.72f), ink, 24, TextAnchor.MiddleCenter);
            button.fontStyle = FontStyle.Bold;
            note = new GUIStyle { fontSize = 17, alignment = TextAnchor.MiddleLeft };
            note.normal.textColor = new Color(0.85f, 0.9f, 1);
        }

        GUIStyle Style(Color rest, Color over, Color text, int size, TextAnchor anchor)
        {
            var style = new GUIStyle
            {
                fontSize = size, alignment = anchor, clipping = TextClipping.Clip,
                border = new RectOffset(16, 16, 16, 16), padding = new RectOffset(18, 18, 6, 6)
            };
            style.normal.background = style.focused.background = Rounded(rest);
            style.hover.background = style.active.background = Rounded(over);
            style.normal.textColor = style.focused.textColor = style.hover.textColor = style.active.textColor = text;
            return style;
        }

        Texture2D Rounded(Color color)
        {
            const int Size = 48;
            const float Radius = 16;
            var texture = new Texture2D(Size, Size, TextureFormat.RGBA32, false)
                { hideFlags = HideFlags.HideAndDontSave, wrapMode = TextureWrapMode.Clamp };
            for (int y = 0; y < Size; ++y)
                for (int x = 0; x < Size; ++x)
                {
                    float dx = Mathf.Max(0, Mathf.Abs(x + 0.5f - Size / 2f) - (Size / 2f - Radius));
                    float dy = Mathf.Max(0, Mathf.Abs(y + 0.5f - Size / 2f) - (Size / 2f - Radius));
                    color.a = Mathf.Clamp01(Radius - Mathf.Sqrt(dx * dx + dy * dy) + 0.5f);
                    texture.SetPixel(x, y, color);
                }
            texture.Apply();
            owned.Add(texture);
            return texture;
        }

        void OnDestroy() { foreach (var item in owned) Destroy(item); }
    }
}
