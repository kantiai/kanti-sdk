using KantiTiny;
using Microsoft.Xna.Framework.Audio;
using System;
public sealed class Guide : IDisposable
{
    SoundEffect clip;
    readonly KantiSpeaker voice;
    public float Mouth { get; private set; }
    public Guide()
    {
        voice=new KantiSpeaker((bytes,rate)=>{
            clip?.Dispose();
            clip=new SoundEffect(bytes,rate,AudioChannels.Mono);
            clip.Play();
        });
        voice.Loudness = v => Mouth=v;
    }
    public void Greet()=>voice.Speak("Welcome back, captain.");
    public void Update()=>voice.Update();
    public void Dispose()=>clip?.Dispose();
}
