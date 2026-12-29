using System;
using System.Diagnostics;
using System.Threading.Tasks;

namespace KantiTiny
{
    public sealed class KantiSpeaker
    {
        public Action<float> Loudness;
        readonly Action<byte[],int> play;
        readonly Stopwatch clock = new Stopwatch();
        Task<short[]> next;
        short[] current;

        public KantiSpeaker(Action<byte[],int> playAudio)
        {
            play = playAudio ?? throw new ArgumentNullException(nameof(playAudio));
        }

        public void Speak(string text, uint seed = Voice.Seed)
        {
            next = Voice.Say(text, seed);
        }

        public void Update()
        {
            if (next != null && next.IsCompleted)
            {
                var done = next;
                next = null;
                current = done.GetAwaiter().GetResult();
                byte[] bytes = new byte[current.Length * 2];
                Buffer.BlockCopy(current, 0, bytes, 0, bytes.Length);
                play(bytes, Voice.SampleRate);
                clock.Restart();
            }
            if (current == null) return;
            int pos = (int)(clock.Elapsed.TotalSeconds * Voice.SampleRate);
            if (pos >= current.Length)
            {
                current = null;
                Loudness?.Invoke(0);
                return;
            }
            double sum=0;
            int end=Math.Min(pos+480,current.Length);
            for(int i=pos;i<end;i++) sum+=(double)current[i]*current[i];
            Loudness?.Invoke((float)Math.Min(1,6*Math.Sqrt(sum/(end-pos))/32768));
        }
    }
}
