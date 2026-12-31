/* Kanti Tiny for SDL3, plain C. Text goes in, speech goes into an SDL_AudioStream.
   Compile kanti.c with your game: cc game.c kanti/kanti.c -lSDL3 -lm */
#ifndef KANTI_SDL3_H
#define KANTI_SDL3_H
#include <SDL3/SDL.h>
#if defined(__cplusplus)
extern "C" {
#endif
int voice_render(const char *text, uint32_t seed, void (*sink)(const int16_t *, int, void *), void *user);

static const SDL_AudioSpec Kanti_Spec = { SDL_AUDIO_S16, 1, 24000 };
typedef struct { SDL_AudioStream *stream; bool failed; } Kanti_Target;

static void Kanti_Put(const int16_t *samples, int n, void *user)
{
    Kanti_Target *t = (Kanti_Target *)user;
    if (!t->failed && !SDL_PutAudioStreamData(t->stream, samples, n*2)) t->failed = true;
}

/* Open the speakers for the voice. NULL on failure, see SDL_GetError. */
static inline SDL_AudioStream *Kanti_OpenVoice(void)
{
    SDL_AudioStream *s = SDL_OpenAudioDeviceStream(SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK, &Kanti_Spec, NULL, NULL);
    if (s) SDL_ResumeAudioStreamDevice(s);
    return s;
}

/* Say a line into a stream whose source format is Kanti_Spec. Sound starts while the rest is
   still being made. Call it from one thread at a time, your main thread or a worker.
   SDL_ClearAudioStream stops a line, SDL_GetAudioStreamQueued is 0 when it has ended. */
static inline bool Kanti_Say(SDL_AudioStream *stream, const char *text, uint32_t seed)
{
    Kanti_Target t = { stream, false };
    if (!stream) return SDL_InvalidParamError("stream");
    if (!text) return SDL_InvalidParamError("text");
    if (voice_render(text, seed ? seed : 0x5EED1234u, Kanti_Put, &t)) return SDL_SetError("No speech in this text");
    return !t.failed && SDL_FlushAudioStream(stream);
}
#if defined(__cplusplus)
}
#endif
#endif
