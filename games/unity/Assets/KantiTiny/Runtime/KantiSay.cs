using System;
using System.Threading.Tasks;
using UnityEngine;
using UnityEngine.Events;

namespace KantiTiny
{
    /// <summary>Speaks English text through the AudioSource on the same GameObject.</summary>
    [RequireComponent(typeof(AudioSource))]
    [AddComponentMenu("Kanti Tiny/Kanti Say")]
    public sealed class KantiSay : MonoBehaviour
    {
        /// <summary>Called every frame while a line plays, from 0 (silent) to 1 (loud), and once with 0 at the end.</summary>
        [Tooltip("Called every frame while a line plays, from 0 (silent) to 1 (loud).")]
        public UnityEvent<float> loudness = new UnityEvent<float>();
        AudioSource speaker;
        AudioClip owned;
        float[] data;
        int request;

        /// <summary>True while a line made by this component is playing.</summary>
        public bool IsSpeaking => owned && speaker && speaker.isPlaying;

        /// <summary>Speaks a line. Use this one from a Button or any other UnityEvent. Errors go to the Console.</summary>
        public async void Play(string text)
        {
            try { await Speak(text); }
            catch (Exception e) { Debug.LogException(e, this); }
        }

        /// <summary>Stops the current line, or drops one that is still being made.</summary>
        public void Stop() { ++request; Release(); }

        /// <summary>Makes the samples of a line without playing them: 16-bit mono at 24,000 Hz.</summary>
        public Task<short[]> Say(string text, uint seed = Voice.Seed) => Voice.Say(text, seed);
        /// <summary>Hands over blocks of samples as they are made. Except on the web, the callback runs on a worker thread.</summary>
        public Task Stream(string text, Action<short[]> onSamples, uint seed = Voice.Seed)
            => Voice.Stream(text, onSamples, seed);

        /// <summary>Speaks a line and replaces the one before it. The task ends when the sound starts.</summary>
        public async Task Speak(string text, uint seed = Voice.Seed)
        {
            int ticket = ++request;
            var pcm = await Say(text, seed);
            if (!this || !isActiveAndEnabled || ticket != request) return;
            var samples = new float[pcm.Length];
            for (int i = 0; i < pcm.Length; i++)
            {
                samples[i] = pcm[i] / 32768f;
                if ((i & 65535) == 65535)
                {
                    await Task.Yield();
                    if (!this || ticket != request) return;
                }
            }
            Release();
            speaker = GetComponent<AudioSource>();
            data = samples;
            owned = AudioClip.Create("Kanti Tiny", data.Length, 1, Voice.SampleRate, false);
            owned.SetData(data, 0);
            speaker.clip = owned;
            speaker.loop = false;
            speaker.Play();
        }

        void Update()
        {
            if (!owned) return;
            if (!speaker.isPlaying || speaker.clip != owned) { Release(); return; }
            int start = speaker.timeSamples;
            int end = Math.Min(start + 480, data.Length);
            float sum = 0;
            for (int i = start; i < end; ++i) sum += data[i] * data[i];
            loudness.Invoke(Mathf.Clamp01(6 * Mathf.Sqrt(sum / Math.Max(1, end - start))));
        }

        void Release()
        {
            if (!owned) return;
            if (speaker && speaker.clip == owned) { speaker.Stop(); speaker.clip = null; }
            Destroy(owned);
            owned = null;
            data = null;
            loudness.Invoke(0);
        }

        void OnDisable() => Stop();
    }
}
