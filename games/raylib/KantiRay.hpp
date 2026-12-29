#pragma once
#include "raylib.h"
#include "../native/kanti.hpp"
namespace kanti {
class Speaker : public Pending {
    Sound audio{};
    double start=0;
    bool active=false;
public:
    Speaker()=default;
    Speaker(const Speaker&)=delete;
    ~Speaker(){if(active)UnloadSound(audio);}
    void update(){
        if(ready()){
            auto pcm=next.get();
            Wave wave{static_cast<unsigned>(pcm.size()),sampleRate,16,1,pcm.data()};
            Sound fresh=LoadSoundFromWave(wave);
            if(!fresh.frameCount)throw std::runtime_error("Open the raylib audio device first.");
            if(active)UnloadSound(audio);
            samples=std::move(pcm);
            audio=fresh;
            active=true;
            PlaySound(audio);
            start=GetTime();
        }
        if(active)meter(IsSoundPlaying(audio)?size_t((GetTime()-start)*sampleRate):samples.size());
    }
};
}
