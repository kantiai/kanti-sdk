#include "../KantiSDL.hpp"
#include <iostream>
int main(){
    if(!SDL_Init(SDL_INIT_AUDIO))return 1;
    float maximum=0;
    {
        kanti::Speaker npc;
        npc.loudness=[&](float v){maximum=std::max(maximum,v);};
        npc.speak("The ferry leaves at six.");
        for(int i=0;i<350;i++){
            npc.update();
            SDL_Delay(10);
        }
    }
    SDL_Quit();
    std::cout<<"Mouth peak "<<maximum<<"\n";
    return maximum>0?0:1;
}
