using System;
using System.Threading.Tasks;
using UnityEngine;
using UnityEngine.Events;

namespace KantiTiny
{
    [RequireComponent(typeof(AudioSource))]
    public sealed class KantiSay : MonoBehaviour
    {
        public UnityEvent<float> loudness = new UnityEvent<float>();
        AudioSource speaker;
        AudioClip owned;
        float[] data;
        int request;

        public Task<short[]> Say(string text, uint seed = Voice.Seed) => Voice.Say(text, seed);
        public Task Stream(string text, Action<short[]> onSamples, uint seed = Voice.Seed)
            => Voice.Stream(text, onSamples, seed);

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
        void OnDisable() { ++request; Release(); }
    }
}
