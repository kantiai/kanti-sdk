using Kanti.Tts;
using Microsoft.Xna.Framework.Audio;

namespace Kanti.MonoGame;

/// <summary>
/// One talking character. The voice is made on its own thread, offline.
/// Call <see cref="Update"/> once per frame from your game's Update.
/// </summary>
public sealed class KantiVoice : IDisposable
{
    private Task<short[]>? _pending;
    private short[]? _line;
    private SoundEffect? _effect;
    private SoundEffectInstance? _sound;
    private long _start;
    private float _volume = 1, _pitch, _pan;

    /// <summary>How loud the voice is right now, from 0 to 1. Put it on a mouth.</summary>
    public float Loudness { get; private set; }

    /// <summary>True from Speak until the line has ended.</summary>
    public bool IsSpeaking => _pending != null || _line != null;

    /// <summary>Raised from Update when a line has played to its end.</summary>
    public event EventHandler? Ended;

    /// <summary>From 0 to 1. Also changes the line that is playing.</summary>
    public float Volume { get => _volume; set { _volume = value; if (_sound != null) _sound.Volume = value; } }

    /// <summary>From -1 (left) to 1 (right). Also changes the line that is playing.</summary>
    public float Pan { get => _pan; set { _pan = value; if (_sound != null) _sound.Pan = value; } }

    /// <summary>From -1 (an octave lower, a big creature) to 1 (an octave higher), for the next line.</summary>
    public float Pitch
    {
        get => _pitch;
        set
        {
            if (IsSpeaking) throw new InvalidOperationException("Set the pitch between two lines.");
            _pitch = value;
        }
    }

    /// <summary>Says a line. It replaces the line that is playing. Another seed gives another reading.</summary>
    public void Speak(string text, uint seed = KantiEngine.DefaultSeed)
    {
        if (string.IsNullOrWhiteSpace(text) || text.Contains('\0'))
            throw new ArgumentException("Enter some English text.", nameof(text));
        Stop();
        _pending = Task.Run(() => KantiEngine.Say(text, seed));
    }

    /// <summary>Stops the line at once. Ended is not raised.</summary>
    public void Stop()
    {
        _pending = null;
        _line = null;
        Loudness = 0;
        _sound?.Dispose();
        _effect?.Dispose();
        _sound = null;
        _effect = null;
    }

    /// <summary>Starts a finished line, moves the loudness on and notices the end.</summary>
    public void Update()
    {
        if (_pending is { IsCompleted: true } done)
        {
            _pending = null;
            _line = done.GetAwaiter().GetResult();
            var bytes = new byte[_line.Length * 2];
            Buffer.BlockCopy(_line, 0, bytes, 0, bytes.Length);
            _effect = new SoundEffect(bytes, KantiEngine.SampleRate, AudioChannels.Mono);
            _sound = _effect.CreateInstance();
            _sound.Volume = _volume;
            _sound.Pitch = _pitch;
            _sound.Pan = _pan;
            _sound.Play();
            _start = Environment.TickCount64;
        }
        if (_line == null) return;
        var speed = KantiEngine.SampleRate * Math.Pow(2, _pitch) / 1000;
        var from = (int)((Environment.TickCount64 - _start) * speed);
        if (from < _line.Length)
        {
            var to = Math.Min(from + KantiEngine.SampleRate / 50, _line.Length);
            double sum = 0;
            for (var i = from; i < to; i++) sum += (double)_line[i] * _line[i];
            Loudness = (float)Math.Min(1, 6 * Math.Sqrt(sum / (to - from)) / 32768);
        }
        else
        {
            Loudness = 0;
            if (_sound!.State == SoundState.Playing) return;
            Stop();
            Ended?.Invoke(this, EventArgs.Empty);
        }
    }

    /// <inheritdoc/>
    public void Dispose() => Stop();
}
