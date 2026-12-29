#pragma once
#include <SDL3/SDL.h>
#include "../native/kanti.hpp"
namespace kanti {
class Speaker : public Pending {
    SDL_AudioStream* audio=nullptr;
public:
    Speaker()=default;
    Speaker(const Speaker&)=delete;
    ~Speaker(){if(audio)SDL_DestroyAudioStream(audio);}
    void update(){
        if(ready()){
            auto pcm=next.get();
            if(!audio) {
                SDL_AudioSpec spec{SDL_AUDIO_S16,1,sampleRate};
                audio=SDL_OpenAudioDeviceStream(SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK,&spec,nullptr,nullptr);
            }
            if(!audio || !SDL_ClearAudioStream(audio) ||
               !SDL_PutAudioStreamData(audio,pcm.data(),int(pcm.size()*2)) ||
               !SDL_FlushAudioStream(audio) || !SDL_ResumeAudioStreamDevice(audio))
                throw std::runtime_error(SDL_GetError());
            samples=std::move(pcm);
        }
        if(audio){
            int queued=SDL_GetAudioStreamQueued(audio);
            if(queued<0)throw std::runtime_error(SDL_GetError());
            meter(samples.size()-std::min(samples.size(),size_t(queued)/2));
        }
    }
};
}
