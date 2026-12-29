using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Threading.Tasks;

namespace KantiTiny
{
    public static class Voice
    {
        public const int SampleRate = 24000;
        public const uint Seed = 0x5EED1234;
        public static async Task<short[]> Say(string text, uint seed = Seed)
        {
            var pcm = new List<short>();
            await Stream(text, pcm.AddRange, seed).ConfigureAwait(false);
            return pcm.ToArray();
        }

        public static Task Stream(string text, Action<short[]> onSamples, uint seed = Seed)
        {
            if (string.IsNullOrWhiteSpace(text) || text.IndexOf('\0') >= 0)
                throw new ArgumentException("Enter non-empty English text without NUL.", nameof(text));
            if (onSamples == null) throw new ArgumentNullException(nameof(onSamples));
            return Render(text, onSamples, seed);
        }

#if UNITY_WEBGL && !UNITY_EDITOR
        [DllImport("__Internal")] static extern int KantiStart(string text, uint seed);
        [DllImport("__Internal")] static extern int KantiRead(int id, [Out] short[] buffer);
        [DllImport("__Internal")] static extern void KantiClose(int id);
        static async Task Render(string text, Action<short[]> output, uint seed)
        {
            int id = KantiStart(text, seed);
            var block = new short[4800];
            try
            {
                while (true)
                {
                    int n = KantiRead(id, block);
                    if (n == -1) return;
                    if (n < -1) throw new InvalidOperationException("Voice worker failed.");
                    if (n == 0) { await Task.Yield(); continue; }
                    var copy = new short[n];
                    Array.Copy(block, copy, n);
                    output(copy);
                }
            }
            finally { KantiClose(id); }
        }
#else
#if UNITY_IOS && !UNITY_EDITOR
        const string Library = "__Internal";
#else
        const string Library = "kanti";
#endif
        [UnmanagedFunctionPointer(CallingConvention.Cdecl)]
        delegate void Sink(IntPtr samples, int count, IntPtr user);
        [DllImport(Library, CallingConvention = CallingConvention.Cdecl)]
        static extern int voice_render([MarshalAs(UnmanagedType.LPUTF8Str)] string text,
                                       uint seed, Sink sink, IntPtr user);
        static readonly object Gate = new object();
        sealed class Job
        {
            public Action<short[]> Output;
            public Exception Error;
        }

        [AOT.MonoPInvokeCallback(typeof(Sink))]
        static void Receive(IntPtr samples, int count, IntPtr user)
        {
            var job = (Job)GCHandle.FromIntPtr(user).Target;
            if (job.Error != null) return;
            try
            {
                var copy = new short[count];
                Marshal.Copy(samples, copy, 0, count);
                job.Output(copy);
            }
            catch (Exception e) { job.Error = e; }
        }

        static Task Render(string text, Action<short[]> output, uint seed)
        {
            return Task.Run(() =>
            {
                var job = new Job { Output = output };
                var handle = GCHandle.Alloc(job);
                try
                {
                    int status;
                    lock (Gate) status = voice_render(text, seed, Receive, GCHandle.ToIntPtr(handle));
                    if (job.Error != null) throw job.Error;
                    if (status != 0) throw new InvalidOperationException("No speech in this line.");
                }
                finally { handle.Free(); }
            });
        }
#endif
    }
}
