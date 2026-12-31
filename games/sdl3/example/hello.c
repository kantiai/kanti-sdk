/* The shortest program that talks with SDL3. */
#include "../kanti_sdl3.h"

int main(int argc, char *argv[])
{
    if (!SDL_Init(SDL_INIT_AUDIO)) return 1;
    SDL_AudioStream *voice = Kanti_OpenVoice();
    if (!Kanti_Say(voice, argc > 1 ? argv[1] : "The ferry leaves at six.", 0)) {
        SDL_Log("%s", SDL_GetError());
        return 1;
    }
    while (SDL_GetAudioStreamQueued(voice) > 0) SDL_Delay(20);
    SDL_Delay(200); /* the last bit is still in the speakers */
    SDL_DestroyAudioStream(voice);
    SDL_Quit();
    return 0;
}
