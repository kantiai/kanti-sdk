#include "../KantiRay.hpp"
int main(){
    InitWindow(540,360,"Kanti Tiny");
    SetTargetFPS(60);
    InitAudioDevice();
    {
        float mouth=0;
        kanti::Speaker npc;
        npc.loudness=[&](float level){mouth=level;};
        npc.speak("Welcome back, captain.");
        while(!WindowShouldClose()){
            npc.update();
            BeginDrawing();
            ClearBackground(DARKBLUE);
            DrawCircle(270,180,116,ORANGE);
            DrawCircle(231,156,9,BLACK);
            DrawCircle(309,156,9,BLACK);
            DrawRectangle(241,205,58,4+int(mouth*50),BLACK);
            EndDrawing();
        }
    }
    CloseAudioDevice();
    CloseWindow();
}
